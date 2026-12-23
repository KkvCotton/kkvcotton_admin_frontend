class AppConfig {
  AppConfig._();

  static const String appName = 'KKV Cotton';
  static const String customerAppName = 'KKV Cotton Store';
  static const String adminAppName = 'KKV Cotton Admin';
  static const String appVersion = '1.0.0';

  // Overridable at compile/run time via: flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8100/api/v1
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://kkvcotton-admin-backend.onrender.com/api/v1',
  );

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 15);
  static const Duration sendTimeout = Duration(seconds: 20);

  // Pagination defaults matching Spring Boot backend
  static const int defaultPageSize = 10;
  static const int defaultPage = 0;
}
