import 'dart:async';
import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../constants/api_endpoints.dart';
import '../exceptions/app_exception.dart';
import '../storage/token_storage.dart';

class AuthInterceptor extends QueuedInterceptor {
  final TokenStorage tokenStorage;
  final Dio tokenDio;
  final void Function()? onSessionExpired;

  bool _isRefreshing = false;
  final List<Completer<String?>> _refreshCompleters = [];

  AuthInterceptor({
    required this.tokenStorage,
    required this.tokenDio,
    this.onSessionExpired,
  });

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    // Skip authorization header for public auth routes
    final isPublicEndpoint = options.path.contains(ApiEndpoints.login) ||
        options.path.contains(ApiEndpoints.refresh) ||
        options.path.contains(ApiEndpoints.forgotPassword) ||
        options.path.contains(ApiEndpoints.resetPassword);

    if (!isPublicEndpoint) {
      final isLogoutEndpoint = options.path.contains(ApiEndpoints.logout);
      var token = tokenStorage.getAccessToken();

      if (token == null || token.isEmpty || tokenStorage.isAccessTokenExpired()) {
        final refreshToken = tokenStorage.getRefreshToken();
        if (refreshToken != null && refreshToken.isNotEmpty && !isLogoutEndpoint) {
          final refreshedToken = await _executeTokenRefresh(refreshToken);
          if (refreshedToken != null && refreshedToken.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $refreshedToken';
            return handler.next(options);
          }
          await _handleLogout();
          return _rejectUnauthorized(
            options,
            handler,
            'Authentication session is invalid or expired. Please sign in.',
          );
        } else if (!isLogoutEndpoint) {
          await _handleLogout();
          return _rejectUnauthorized(
            options,
            handler,
            'Authentication required. Please sign in.',
          );
        }
      }

      token = tokenStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }

    return handler.next(options);
  }

  @override
  Future<void> onError(DioException err, ErrorInterceptorHandler handler) async {
    final response = err.response;
    final request = err.requestOptions;

    // Check if error is 401 Unauthorized and not already retried
    final isRefreshEndpoint = request.path.contains(ApiEndpoints.refresh);
    final isLoginEndpoint = request.path.contains(ApiEndpoints.login);
    final alreadyRetried = request.extra['retried'] == true;

    if (response?.statusCode == 401 && !isRefreshEndpoint && !isLoginEndpoint && !alreadyRetried) {
      final latestAccessToken = tokenStorage.getAccessToken();
      final sentAuth = request.headers['Authorization']?.toString();
      if (latestAccessToken != null &&
          latestAccessToken.isNotEmpty &&
          !tokenStorage.isAccessTokenExpired() &&
          sentAuth != 'Bearer $latestAccessToken') {
        request.headers['Authorization'] = 'Bearer $latestAccessToken';
        request.extra['retried'] = true;

        final retryResponse = await tokenDio.fetch(request);
        return handler.resolve(retryResponse);
      }

      final refreshToken = tokenStorage.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        await _handleLogout();
        return handler.next(err);
      }

      try {
        final newAccessToken = await _executeTokenRefresh(refreshToken);
        if (newAccessToken != null) {
          // Retry original request with new token
          request.headers['Authorization'] = 'Bearer $newAccessToken';
          request.extra['retried'] = true;

          final retryResponse = await tokenDio.fetch(request);
          return handler.resolve(retryResponse);
        } else {
          await _handleLogout();
          return handler.next(err);
        }
      } catch (e) {
        await _handleLogout();
        return handler.next(err);
      }
    }

    return handler.next(err);
  }

  Future<String?> _executeTokenRefresh(String refreshToken) async {
    if (_isRefreshing) {
      final completer = Completer<String?>();
      _refreshCompleters.add(completer);
      return completer.future;
    }

    _isRefreshing = true;

    try {
      final response = await tokenDio.post(
        '${AppConfig.apiBaseUrl}${ApiEndpoints.refresh}',
        data: {'refreshToken': refreshToken},
        options: Options(
          headers: {'Content-Type': 'application/json'},
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      if (response.statusCode == 200 && response.data != null) {
        final data = response.data['data'] as Map<String, dynamic>?;
        final newAccessToken = data?['accessToken'] as String?;
        final newRefreshToken = data?['refreshToken'] as String?;

        if (newAccessToken != null && newRefreshToken != null) {
          await tokenStorage.saveTokens(
            accessToken: newAccessToken,
            refreshToken: newRefreshToken,
          );

          for (final c in _refreshCompleters) {
            c.complete(newAccessToken);
          }
          _refreshCompleters.clear();
          return newAccessToken;
        }
      }

      // If response is not 200 (e.g. 401 / 403), refresh token has expired or is revoked
      for (final c in _refreshCompleters) {
        c.complete(null);
      }
      _refreshCompleters.clear();
      return null;
    } catch (_) {
      for (final c in _refreshCompleters) {
        c.complete(null);
      }
      _refreshCompleters.clear();
      return null;
    } finally {
      _isRefreshing = false;
    }
  }

  void _rejectUnauthorized(
    RequestOptions options,
    RequestInterceptorHandler handler,
    String message,
  ) {
    handler.reject(
      DioException(
        requestOptions: options,
        response: Response(
          requestOptions: options,
          statusCode: 401,
          data: {'message': message},
        ),
        type: DioExceptionType.badResponse,
        error: UnauthorizedException(message),
        message: message,
      ),
    );
  }

  Future<void> _handleLogout() async {
    await tokenStorage.clearSession();
    onSessionExpired?.call();
  }
}
