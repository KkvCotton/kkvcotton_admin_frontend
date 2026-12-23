import 'dart:convert';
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

  bool hasRefreshToken() {
    final token = getRefreshToken();
    return token != null && token.isNotEmpty;
  }

  bool isAccessTokenExpired({Duration leeway = const Duration(seconds: 30)}) {
    final token = getAccessToken();
    if (token == null || token.isEmpty) return true;

    final parts = token.split('.');
    if (parts.length != 3) return true;

    try {
      final normalized = base64Url.normalize(parts[1]);
      final payloadJson = utf8.decode(base64Url.decode(normalized));
      final payload = jsonDecode(payloadJson);
      if (payload is! Map<String, dynamic>) return true;

      final exp = payload['exp'];
      if (exp is! num) return true;

      final expiry =
          DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true);
      return !DateTime.now().toUtc().add(leeway).isBefore(expiry);
    } catch (_) {
      return true;
    }
  }

  bool hasValidSession() {
    final token = getAccessToken();
    final hasValidAccess =
        token != null && token.isNotEmpty && !isAccessTokenExpired(leeway: Duration.zero);
    return hasValidAccess || hasRefreshToken();
  }

  Future<void> clearSession() async {
    await _prefs.remove(_accessTokenKey);
    await _prefs.remove(_refreshTokenKey);
    await _prefs.remove(_adminUserKey);
  }
}
