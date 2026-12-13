import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tally/data/remote/account_auth_config.dart';
import 'package:tally/data/remote/supabase_account_auth.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'uses the Supabase SDK for OTP, secure session recovery and sign-out',
    () async {
      await HttpOverrides.runWithHttpOverrides(() async {
        FlutterSecureStorage.setMockInitialValues({});
        const account = '00000000-0000-4000-8000-000000000051';
        const email = 'fixture@example.test';
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        final paths = <String>[];

        server.listen((request) async {
          final raw = await utf8.decoder.bind(request).join();
          paths.add(request.uri.path);
          request.response.headers.contentType = ContentType.json;
          switch (request.uri.path) {
            case '/auth/v1/otp':
              final body = jsonDecode(raw) as Map;
              if (body['email'] != email ||
                  body['create_user'] != false ||
                  body['code_challenge_method'] != 's256') {
                request.response.statusCode = HttpStatus.badRequest;
                request.response.write('{"msg":"Invalid fixture OTP request"}');
              } else {
                request.response.write('{}');
              }
            case '/auth/v1/verify':
              final body = jsonDecode(raw) as Map;
              if (body['email'] != email ||
                  body['token'] != '123456' ||
                  body['type'] != 'email') {
                request.response.statusCode = HttpStatus.badRequest;
                request.response.write(
                  '{"msg":"Invalid fixture verification"}',
                );
              } else {
                request.response.write(
                  jsonEncode({
                    'access_token': _fixtureJwt(account),
                    'refresh_token': 'synthetic-test-refresh-token',
                    'expires_in': 3600,
                    'token_type': 'bearer',
                    'user': {
                      'id': account,
                      'email': email,
                      'aud': 'authenticated',
                      'app_metadata': <String, Object>{},
                      'user_metadata': <String, Object>{},
                      'created_at': '2026-12-11T00:00:00Z',
                    },
                  }),
                );
              }
            case '/auth/v1/logout':
              request.response.statusCode = HttpStatus.noContent;
            default:
              request.response.statusCode = HttpStatus.notFound;
          }
          await request.response.close();
        });

        final config = AccountAuthConfig.parse(
          'http://127.0.0.1:${server.port}',
          'sb_publishable_fixture',
          'dev',
        );
        var auth = await SupabaseAccountAuth.initialize(
          config,
          observeCallbacks: false,
        );
        addTearDown(() => Supabase.instance.dispose());
        await auth.sendEmailCode(email);
        await auth.verifyEmailCode(email, '123456');
        expect(auth.accountId, account);

        // Observe the platform-storage adapter, not the mock server.
        const secure = FlutterSecureStorage(
          aOptions: AndroidOptions(storageNamespace: 'tally_auth_v1'),
          iOptions: IOSOptions(accountName: 'dev.tallyapp.tally.auth'),
        );
        await Future<void>.delayed(const Duration(milliseconds: 20));
        expect(
          await secure.containsKey(key: '${config.storageScope}.session'),
          isTrue,
        );
        await Supabase.instance.dispose();

        auth = await SupabaseAccountAuth.initialize(
          config,
          observeCallbacks: false,
        );
        expect(auth.accountId, account);
        await auth.signOut();
        expect(auth.accountId, isNull);
        expect(
          await secure.containsKey(key: '${config.storageScope}.session'),
          isFalse,
        );
        expect(
          paths,
          containsAllInOrder([
            '/auth/v1/otp',
            '/auth/v1/verify',
            '/auth/v1/logout',
          ]),
        );
      }, _LoopbackHttp());
    },
  );
}

String _fixtureJwt(String accountId) {
  String encode(Map<String, Object> value) =>
      base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
  return '${encode({'alg': 'HS256', 'typ': 'JWT'})}.'
      '${encode({'sub': accountId, 'role': 'authenticated', 'exp': DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600})}.'
      'Zml4dHVyZQ';
}

final class _LoopbackHttp extends HttpOverrides {}
