import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

abstract interface class SyncCursorStorage {
  Future<String?> readCursor(String scopeKey);

  Future<void> writeCursor(String scopeKey, String? cursor);

  Future<String> getOrCreateDeviceId(String scopeKey);
}

final class PreferencesSyncCursorStorage implements SyncCursorStorage {
  PreferencesSyncCursorStorage(this._preferences);

  final SharedPreferences _preferences;

  static String _cursorKey(String scopeKey) => 'tally.sync.cursor.$scopeKey';
  static String _deviceKey(String scopeKey) => 'tally.sync.device_id.$scopeKey';

  @override
  Future<String?> readCursor(String scopeKey) async =>
      _preferences.getString(_cursorKey(scopeKey));

  @override
  Future<void> writeCursor(String scopeKey, String? cursor) async {
    final key = _cursorKey(scopeKey);
    if (cursor == null || cursor.isEmpty) {
      await _preferences.remove(key);
    } else {
      await _preferences.setString(key, cursor);
    }
  }

  @override
  Future<String> getOrCreateDeviceId(String scopeKey) async {
    final key = _deviceKey(scopeKey);
    final existing = _preferences.getString(key);
    if (existing != null && existing.isNotEmpty) return existing;
    final generated = const Uuid().v4();
    await _preferences.setString(key, generated);
    return generated;
  }
}
