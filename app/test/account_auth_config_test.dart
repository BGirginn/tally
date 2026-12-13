import 'package:flutter_test/flutter_test.dart';
import 'package:tally/data/remote/account_auth_config.dart';

void main() {
  test('only accepts its own PKCE callback and one authorization code', () {
    final config = AccountAuthConfig.parse(
      'https://backend.example',
      'sb_publishable_fixture',
      'staging',
    );
    final callback = config.callback.toString();
    expect(config.acceptsCallback(Uri.parse('$callback?code=test')), isTrue);
    for (final invalid in [
      '$callback?code=one&code=two',
      '$callback?code=test&access_token=test',
      '$callback#access_token=test',
      '$callback?invite=test',
      '$callback/',
      'dev.tallyapp.tally://auth/prod/callback?code=test',
      'dev.tallyapp.tally://groups/staging/callback?code=test',
      'https://auth/staging/callback?code=test',
    ]) {
      expect(
        config.acceptsCallback(Uri.parse(invalid)),
        isFalse,
        reason: invalid,
      );
    }
  });

  test(
    'scopes secure storage by environment and rejects privileged config',
    () {
      AccountAuthConfig config(String channel) => AccountAuthConfig.parse(
        'https://backend.example',
        'sb_publishable_fixture',
        channel,
      );
      expect(
        config('staging').storageScope,
        isNot(config('prod').storageScope),
      );
      expect(
        () => AccountAuthConfig.parse(
          'https://backend.example',
          'sb_secret_fixture',
          'prod',
        ),
        throwsFormatException,
      );
      expect(
        () => AccountAuthConfig.parse(
          'http://backend.example',
          'sb_publishable_fixture',
          'prod',
        ),
        throwsFormatException,
      );
    },
  );
}
