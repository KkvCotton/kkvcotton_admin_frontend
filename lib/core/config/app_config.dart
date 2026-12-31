import 'package:flutter/foundation.dart';

class AppConfig {
  AppConfig._();

  static const String appName = 'KKV Cotton';
  static const String customerAppName = 'KKV Cotton Store';
  static const String adminAppName = 'KKV Cotton Admin';
  static const String appVersion = '1.0.0';

  static const String localApiBaseUrl = 'http://localhost:8100/api/v1';
  static const String liveApiBaseUrl =
      'https://kkvcotton-admin-backend.onrender.com/api/v1';

  // Overridable at compile/run time via:
  // flutter run --dart-define=API_BASE_URL=http://192.168.1.39:8100/api/v1
  // For USB Android devices/emulators using localApiBaseUrl, run: adb reverse tcp:8100 tcp:8100
  static const String _envApiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get apiBaseUrl {
    final override = _envApiBaseUrl.trim();
    if (override.isNotEmpty) {
      return override.replaceFirst(RegExp(r'/+$'), '');
    }

    if (kIsWeb) {
      final host = Uri.base.host.toLowerCase();
      final isLocalHost = host.isEmpty ||
          host == 'localhost' ||
          host == '127.0.0.1' ||
          host == '0.0.0.0' ||
          host == '::1' ||
          host == '[::1]';
      return isLocalHost ? localApiBaseUrl : liveApiBaseUrl;
    }

    return kReleaseMode ? liveApiBaseUrl : localApiBaseUrl;
  }

  static String resolveMediaUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return '';
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    final origin = apiBaseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
    if (trimmed.startsWith('/')) {
      return '$origin$trimmed';
    }
    return '$origin/$trimmed';
  }

  static const Duration connectTimeout = Duration(seconds: 45);
  static const Duration receiveTimeout = Duration(seconds: 45);
  static const Duration sendTimeout = Duration(seconds: 45);

  // Pagination defaults matching Spring Boot backend
  static const int defaultPageSize = 10;
  static const int defaultPage = 0;
}
