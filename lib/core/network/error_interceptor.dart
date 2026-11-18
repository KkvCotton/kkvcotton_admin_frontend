import 'package:dio/dio.dart';
import '../exceptions/app_exception.dart';

class ErrorInterceptor extends Interceptor {
  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final appException = _mapDioException(err);
    handler.reject(
      DioException(
        requestOptions: err.requestOptions,
        response: err.response,
        type: err.type,
        error: appException,
        message: appException.message,
      ),
    );
  }

  AppException _mapDioException(DioException err) {
    if (err.type == DioExceptionType.connectionTimeout ||
        err.type == DioExceptionType.sendTimeout ||
        err.type == DioExceptionType.receiveTimeout ||
        err.type == DioExceptionType.connectionError) {
      return NetworkException(
        'Unable to connect to the KKV Cotton backend server at ${err.requestOptions.uri.host}. Please verify that the Spring Boot backend is running.',
      );
    }

    final response = err.response;
    if (response == null) {
      return NetworkException('Network communication failed. Please check your connectivity.');
    }

    final statusCode = response.statusCode ?? 500;
    final dynamic data = response.data;

    String? backendMessage;
    String? errorCode;
    List<String>? validationErrors;

    if (data is Map<String, dynamic>) {
      backendMessage = data['message'] as String?;
      errorCode = data['errorCode'] as String?;
      final rawErrors = data['errors'];
      if (rawErrors is List) {
        validationErrors = rawErrors.map((e) => e.toString()).toList();
      }
    }

    switch (statusCode) {
      case 400:
        return ValidationException(
          backendMessage ?? 'Invalid request parameters submitted.',
          errors: validationErrors,
        );
      case 401:
        return UnauthorizedException(
          backendMessage ?? 'Authentication session is invalid or expired. Please sign in.',
        );
      case 403:
        return ForbiddenException(
          backendMessage ?? 'You do not have administrative permissions to perform this action.',
        );
      case 404:
        // If Spring default 404 or backend route not implemented
        if (data is Map && data.containsKey('status') && data['status'] == 404) {
          return EndpointNotImplementedException(
            err.requestOptions.path,
            'Backend endpoint "${err.requestOptions.path}" is not implemented on the server.',
          );
        }
        return NotFoundException(
          backendMessage ?? 'Requested item was not found.',
        );
      case 409:
        return ConflictException(
          backendMessage ?? 'A record with these details already exists.',
        );
      case 500:
      case 502:
      case 503:
      case 504:
        return ServerException(
          backendMessage ?? 'KKV Cotton backend service is temporarily unavailable. Please try again.',
        );
      default:
        return AppException(
          backendMessage ?? 'An unexpected error occurred (HTTP $statusCode).',
          errorCode: errorCode,
          details: validationErrors,
        );
    }
  }
}
