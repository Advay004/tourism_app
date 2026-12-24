import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _tokenKey = 'auth_token';

  static const _userKey = 'auth_user';

  static const _deviceIdKey = 'device_id';

  static const _deviceRegisteredKey = 'device_registered';

  static const _keepSignedInKey = 'keep_signed_in';

  static const _biometricEnabledKey = 'biometric_enabled';

  static const _notificationsEnabledKey = 'notifications_enabled';

  static const _languageKey = 'language';

  static const _demoPasswordsKey = 'demo_passwords';

  static const _activatedAccountsKey = 'demo_activated_accounts';

  static const _customNoticesKey = 'custom_notices';

  static const _customEventsKey = 'custom_events';

  static const _customPropertiesKey = 'custom_properties';

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  // -------------------------
  // Authentication token
  // -------------------------

  static Future<void> saveAuthToken(String token) async {
    await _secureStorage.write(key: _tokenKey, value: token);
  }

  static Future<String?> getAuthToken() async {
    return _secureStorage.read(key: _tokenKey);
  }

  static Future<void> clearAuthToken() async {
    await _secureStorage.delete(key: _tokenKey);
  }

  // -------------------------
  // Cached signed-in user
  // -------------------------

  static Future<void> saveUserJson(String userJson) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_userKey, userJson);
  }

  static Future<String?> getUserJson() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_userKey);
  }

  static Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_userKey);
  }

  // -------------------------
  // Device identity (sent with login so the backend can require an OTP
  // the first time a device is seen)
  // -------------------------

  static Future<String> getOrCreateDeviceId() async {
    final prefs = await SharedPreferences.getInstance();

    final existing = prefs.getString(_deviceIdKey);
    if (existing != null && existing.isNotEmpty) return existing;

    final random = Random.secure();
    final deviceId =
        'dev_${DateTime.now().millisecondsSinceEpoch}_${random.nextInt(999999)}';

    await prefs.setString(_deviceIdKey, deviceId);

    return deviceId;
  }

  // -------------------------
  // Device registration
  // -------------------------

  static Future<void> setDeviceRegistered(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_deviceRegisteredKey, value);
  }

  static Future<bool> isDeviceRegistered() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_deviceRegisteredKey) ?? false;
  }

  // -------------------------
  // Keep signed in
  // -------------------------

  static Future<void> setKeepSignedIn(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_keepSignedInKey, value);
  }

  static Future<bool> keepSignedIn() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_keepSignedInKey) ?? false;
  }

  // -------------------------
  // Biometric
  // -------------------------

  static Future<void> setBiometricEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_biometricEnabledKey, value);
  }

  static Future<bool> biometricEnabled() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_biometricEnabledKey) ?? false;
  }

  // -------------------------
  // Notifications
  // -------------------------

  static Future<void> setNotificationsEnabled(bool value) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_notificationsEnabledKey, value);
  }

  static Future<bool> notificationsEnabled() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getBool(_notificationsEnabledKey) ?? true;
  }

  // -------------------------
  // Language
  // -------------------------

  static Future<void> setLanguage(String languageCode) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_languageKey, languageCode);
  }

  static Future<String> getLanguage() async {
    final prefs = await SharedPreferences.getInstance();

    return prefs.getString(_languageKey) ?? 'en';
  }

  // -------------------------
  // Demo-mode account storage
  //
  // These only take effect when no API is configured. They let Forgot
  // Password and Activate Account behave realistically without a backend.
  // -------------------------

  static Future<void> saveDemoPassword(String mobile, String password) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decodeMap(prefs.getString(_demoPasswordsKey));

    map[mobile] = password;

    await prefs.setString(_demoPasswordsKey, jsonEncode(map));
  }

  static Future<String?> getDemoPassword(String mobile) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decodeMap(prefs.getString(_demoPasswordsKey));

    return map[mobile]?.toString();
  }

  static Future<void> saveActivatedAccount(
    String mobile,
    Map<String, dynamic> userJson,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decodeMap(prefs.getString(_activatedAccountsKey));

    map[mobile] = userJson;

    await prefs.setString(_activatedAccountsKey, jsonEncode(map));
  }

  static Future<Map<String, dynamic>?> getActivatedAccount(
    String mobile,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final map = _decodeMap(prefs.getString(_activatedAccountsKey));
    final raw = map[mobile];

    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }

  // -------------------------
  // Locally added notices, events & properties (frontend persistence)
  // -------------------------

  static Future<List<Map<String, dynamic>>> getCustomNotices() =>
      _getJsonList(_customNoticesKey);

  static Future<void> saveCustomNotices(List<Map<String, dynamic>> items) =>
      _saveJsonList(_customNoticesKey, items);

  static Future<List<Map<String, dynamic>>> getCustomEvents() =>
      _getJsonList(_customEventsKey);

  static Future<void> saveCustomEvents(List<Map<String, dynamic>> items) =>
      _saveJsonList(_customEventsKey, items);

  static Future<List<Map<String, dynamic>>> getCustomProperties() =>
      _getJsonList(_customPropertiesKey);

  static Future<void> saveCustomProperties(List<Map<String, dynamic>> items) =>
      _saveJsonList(_customPropertiesKey, items);

  static Future<List<Map<String, dynamic>>> _getJsonList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.trim().isEmpty) return <Map<String, dynamic>>[];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (_) {
      // Ignore corrupted local cache.
    }
    return <Map<String, dynamic>>[];
  }

  static Future<void> _saveJsonList(
    String key,
    List<Map<String, dynamic>> items,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }

  static Map<String, dynamic> _decodeMap(String? raw) {
    if (raw == null || raw.trim().isEmpty) return <String, dynamic>{};

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {
      // Corrupted value: start from scratch.
    }

    return <String, dynamic>{};
  }
}
