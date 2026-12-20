import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/json.dart';
import 'app_data.dart';

/// Saves the app data and the signed-in user on the device.
/// When the Laravel API arrives, this is the class to replace.
class LocalStorage {
  LocalStorage(this._prefs);

  static const _dataKey = 'internify_data_v2';
  static const _sessionKey = 'internify_session_v2';

  final SharedPreferences _prefs;

  static Future<LocalStorage> open() async => LocalStorage(await SharedPreferences.getInstance());

  /// null on first launch (or if the saved data cannot be read).
  AppData? loadData() {
    final raw = _prefs.getString(_dataKey);
    if (raw == null) return null;
    try {
      return AppData.fromJson(jsonDecode(raw) as Json);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveData(AppData data) => _prefs.setString(_dataKey, jsonEncode(data.toJson()));

  String? loadSession() => _prefs.getString(_sessionKey);

  Future<void> saveSession(String? userId) =>
      userId == null ? _prefs.remove(_sessionKey) : _prefs.setString(_sessionKey, userId);

  Future<void> clear() async {
    await _prefs.remove(_dataKey);
    await _prefs.remove(_sessionKey);
  }
}
