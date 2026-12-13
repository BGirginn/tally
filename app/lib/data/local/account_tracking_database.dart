import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart' show QueryExecutor;
import 'package:drift/native.dart';

import 'tracking_database.dart';

abstract interface class AccountDatabaseKeys {
  Future<String?> read(String accountId);
  Future<void> write(String accountId, String key);
}

enum AccountStorageFailure {
  missingKey,
  keyStoreUnavailable,
  cipherUnavailable,
  databaseUnavailable,
}

final class AccountStorageException implements Exception {
  const AccountStorageException(this.kind);

  final AccountStorageFailure kind;

  @override
  String toString() => 'AccountStorageException(${kind.name})';
}

/// Opens the local database for an authenticated account ID. The caller owns
/// the returned connection and closes it before changing account.
final class AccountTrackingDatabases {
  AccountTrackingDatabases(this.directory, this.keys);

  final Directory directory;
  final AccountDatabaseKeys keys;

  static final _opens = <String, Future<void>>{};
  static final _accountIdPattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$',
  );
  static final _keyPattern = RegExp(r'^[0-9a-f]{64}$');

  Future<TrackingDatabase> open(String accountId) async {
    final id = accountId.toLowerCase();
    if (!_accountIdPattern.hasMatch(id)) {
      throw ArgumentError('An account UUID is required.');
    }

    final file = File('${directory.absolute.path}/$id.sqlite');
    final previous = _opens[file.path] ?? Future<void>.value();
    final operation = previous.then((_) => _open(id, file));
    final queued = operation.then<void>(
      (_) {},
      onError: (Object _, StackTrace _) {},
    );
    _opens[file.path] = queued;
    try {
      return await operation;
    } finally {
      if (identical(_opens[file.path], queued)) _opens.remove(file.path);
    }
  }

  Future<TrackingDatabase> _open(String accountId, File file) async {
    RandomAccessFile? lock;
    TrackingDatabase? database;
    try {
      await directory.create(recursive: true);
      lock = await File('${file.path}.lock').open(mode: FileMode.append);
      await lock.lock(FileLock.exclusive);

      final key = await _keyFor(accountId, file);
      database = TrackingDatabase(_encryptedExecutor(file, key));
      // Force cipher validation and schema initialization before returning.
      await database.customSelect('SELECT 1').getSingle();
      return database;
    } on AccountStorageException {
      await database?.close();
      rethrow;
    } catch (_) {
      await database?.close();
      throw const AccountStorageException(
        AccountStorageFailure.databaseUnavailable,
      );
    } finally {
      await lock?.close();
    }
  }

  Future<String> _keyFor(String accountId, File file) async {
    String? key;
    try {
      key = await keys.read(accountId);
    } catch (_) {
      throw const AccountStorageException(
        AccountStorageFailure.keyStoreUnavailable,
      );
    }

    if (key != null) {
      if (!_keyPattern.hasMatch(key)) {
        throw const AccountStorageException(
          AccountStorageFailure.keyStoreUnavailable,
        );
      }
      return key;
    }
    if (await file.exists()) {
      throw const AccountStorageException(AccountStorageFailure.missingKey);
    }

    final entropy = Random.secure();
    final generated = List.generate(
      32,
      (_) => entropy.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    try {
      await keys.write(accountId, generated);
      if (await keys.read(accountId) != generated) {
        throw const AccountStorageException(
          AccountStorageFailure.keyStoreUnavailable,
        );
      }
    } catch (_) {
      throw const AccountStorageException(
        AccountStorageFailure.keyStoreUnavailable,
      );
    }
    return generated;
  }
}

// Capture only the path and the validated key in the worker isolate.
QueryExecutor _encryptedExecutor(File file, String key) {
  return NativeDatabase.createInBackground(
    file,
    setup: (raw) {
      if (raw.select('PRAGMA cipher').isEmpty) {
        throw const AccountStorageException(
          AccountStorageFailure.cipherUnavailable,
        );
      }

      try {
        raw.execute("PRAGMA cipher = 'chacha20'");
        final cipher = raw.select('PRAGMA cipher').single.values.single;
        if (cipher != 'chacha20') {
          throw const AccountStorageException(
            AccountStorageFailure.cipherUnavailable,
          );
        }
        raw.execute('PRAGMA memory_security = ON');
        raw.execute("PRAGMA key = 'raw:hex:$key'");
        raw.execute('PRAGMA temp_store = MEMORY');
        raw.execute('PRAGMA busy_timeout = 5000');
        raw.select('SELECT count(*) FROM sqlite_schema');
      } on AccountStorageException {
        rethrow;
      } catch (_) {
        // SQLite errors can include SQL text. Keep the key out of failures.
        throw const AccountStorageException(
          AccountStorageFailure.databaseUnavailable,
        );
      }
    },
  );
}
