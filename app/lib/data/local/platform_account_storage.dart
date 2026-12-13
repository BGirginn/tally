import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'account_tracking_database.dart';

const _directoryChannel = MethodChannel('dev.tallyapp.tally/account_storage');

Future<Directory> prepareAccountStorageDirectory() async {
  if (!Platform.isIOS && !Platform.isAndroid) {
    throw UnsupportedError(
      'Protected account storage requires iOS or Android.',
    );
  }
  final path = await _directoryChannel.invokeMethod<String>('prepareDirectory');
  if (path == null || path.isEmpty) {
    throw const AccountStorageException(
      AccountStorageFailure.databaseUnavailable,
    );
  }
  return Directory(path).create(recursive: true);
}

Future<AccountTrackingDatabases> openPlatformAccountStorage({
  required String environment,
}) async {
  if (!RegExp(r'^[a-f0-9]{64}$').hasMatch(environment)) {
    throw ArgumentError('An account storage scope hash is required.');
  }
  final root = await prepareAccountStorageDirectory();
  return AccountTrackingDatabases(
    Directory('${root.path}/$environment'),
    PlatformAccountDatabaseKeys(environment: environment),
  );
}

final class PlatformAccountDatabaseKeys implements AccountDatabaseKeys {
  const PlatformAccountDatabaseKeys({
    this.environment = 'local',
    this.storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(
        storageNamespace: 'tally_account_keys_v1',
        resetOnError: false,
        migrateOnAlgorithmChange: false,
      ),
      iOptions: IOSOptions(
        accountName: 'dev.tallyapp.tally.account-keys',
        accessibility: KeychainAccessibility.first_unlock_this_device,
      ),
    ),
  });

  final FlutterSecureStorage storage;
  final String environment;

  String _item(String accountId) => 'tally.db.v1.$environment.$accountId';

  @override
  Future<String?> read(String accountId) => storage.read(key: _item(accountId));

  @override
  Future<void> write(String accountId, String key) =>
      storage.write(key: _item(accountId), value: key);
}
