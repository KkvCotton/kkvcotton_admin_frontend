import 'package:shared_preferences/shared_preferences.dart';

class TokenStorage {
  TokenStorage(this._prefs);

  final SharedPreferences _prefs;

  static const String _accessTokenKey = 'kkv_access_token';
  static const String _refreshTokenKey = 'kkv_refresh_token';
  static const String _adminUserKey = 'kkv_admin_profile';

  String? getAccessToken() {
    return _prefs.getString(_accessTokenKey);
  }

  Future<bool> saveAccessToken(String token) async {
    return _prefs.setString(_accessTokenKey, token);
  }

  String? getRefreshToken() {
    return _prefs.getString(_refreshTokenKey);
  }

  Future<bool> saveRefreshToken(String token) async {
    return _prefs.setString(_refreshTokenKey, token);
  }

  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await _prefs.setString(_accessTokenKey, accessToken);
    await _prefs.setString(_refreshTokenKey, refreshToken);
  }

  String? getAdminProfileRaw() {
    return _prefs.getString(_adminUserKey);
  }

  Future<bool> saveAdminProfileRaw(String profileJson) async {
    return _prefs.setString(_adminUserKey, profileJson);
  }

  bool hasValidSession() {
    final token = getAccessToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> clearSession() async {
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshTokenKey);
    await _prefs.remove(_adminUserKey);
  }
}
