class AppConfig {
  AppConfig._();

  static const String appName = 'KKV Cotton';
  static const String customerAppName = 'KKV Cotton Store';
  static const String adminAppName = 'KKV Cotton Admin';
  static const String appVersion = '1.0.0';

  // Overridable at compile/run time via: flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8100/api/v1
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
<<<<<<< HEAD
    defaultValue: 'https://kkvcotton-admin-backend.onrender.com/api/v1',
=======
    defaultValue: 'http://localhost:8100/api/v1',
>>>>>>> e48a9cc9eb0510fdef77c4a043e8c2ed57e432f3
  );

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
