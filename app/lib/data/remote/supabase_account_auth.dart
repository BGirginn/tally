import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../features/account/account_auth.dart';
import 'account_auth_config.dart';

final class SupabaseAccountAuth implements AccountAuth {
  SupabaseAccountAuth._(this.client, this._config, this._sessionStorage);

  static Future<SupabaseAccountAuth> initialize(
    AccountAuthConfig config, {
    bool observeCallbacks = true,
  }) async {
    final storage = _SecureSessionStorage(config.storageScope);
    final supabase = await Supabase.initialize(
      url: config.url.origin,
      publishableKey: config.publishableKey,
      debug: false,
      authOptions: FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
        localStorage: storage,
        pkceAsyncStorage: storage,
        detectSessionInUri: observeCallbacks,
        detectSessionInUriPredicate: config.acceptsCallback,
      ),
    );
    return SupabaseAccountAuth._(supabase.client, config, storage);
  }

  final SupabaseClient client;
  final AccountAuthConfig _config;
  final _SecureSessionStorage _sessionStorage;
  final _localSignOut = StreamController<String?>.broadcast(sync: true);

  GoTrueClient get _auth => client.auth;

  @override
  String? get accountId => _auth.currentSession?.user.id;

  @override
  Stream<String?> get accountChanges => Stream<String?>.multi((events) {
    final subscription = _auth.onAuthStateChange.listen((event) {
      if (event.session != null ||
          event.event == AuthChangeEvent.signedOut ||
          event.event == AuthChangeEvent.initialSession) {
        events.add(event.session?.user.id);
      }
    }, onError: events.addError);
    final local = _localSignOut.stream.listen(events.add);
    events.onCancel = () async {
      await subscription.cancel();
      await local.cancel();
    };
  }).distinct();

  @override
  Future<void> sendEmailCode(String email) =>
      _auth.signInWithOtp(email: email, shouldCreateUser: false);

  @override
  Future<void> verifyEmailCode(String email, String code) async {
    await _auth.verifyOTP(email: email, token: code, type: OtpType.email);
  }

  @override
  Future<void> openProvider(AccountProvider provider) async {
    final opened = await _auth.signInWithOAuth(switch (provider) {
      AccountProvider.apple => OAuthProvider.apple,
      AccountProvider.google => OAuthProvider.google,
    }, redirectTo: _config.callback.toString());
    if (!opened) throw StateError('Could not start authentication.');
  }

  @override
  Future<void> signOut() async {
    await _sessionStorage.removePersistedSession();
    try {
      await _auth.signOut(scope: SignOutScope.local);
    } finally {
      if (_auth.currentSession == null) _localSignOut.add(null);
    }
  }
}

final class _SecureSessionStorage extends LocalStorage
    implements GotrueAsyncStorage {
  _SecureSessionStorage(this.scope);

  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      storageNamespace: 'tally_auth_v1',
      resetOnError: false,
      migrateOnAlgorithmChange: false,
    ),
    iOptions: IOSOptions(
      accountName: 'dev.tallyapp.tally.auth',
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  final String scope;
  Future<void> _writes = Future.value();

  String get _sessionKey => '$scope.session';
  String _pkceKey(String item) => '$scope.pkce.$item';

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> hasAccessToken() async => await accessToken() != null;

  @override
  Future<String?> accessToken() async {
    await _writes;
    return _storage.read(key: _sessionKey);
  }

  @override
  Future<void> persistSession(String persistSessionString) => _update(
    () => _storage.write(key: _sessionKey, value: persistSessionString),
  );

  @override
  Future<void> removePersistedSession() =>
      _update(() => _storage.delete(key: _sessionKey));

  @override
  Future<String?> getItem({required String key}) async {
    await _writes;
    return _storage.read(key: _pkceKey(key));
  }

  @override
  Future<void> setItem({required String key, required String value}) =>
      _update(() => _storage.write(key: _pkceKey(key), value: value));

  @override
  Future<void> removeItem({required String key}) =>
      _update(() => _storage.delete(key: _pkceKey(key)));

  Future<void> _update(Future<void> Function() command) {
    final result = _writes.then((_) => command());
    _writes = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return result;
  }
}
