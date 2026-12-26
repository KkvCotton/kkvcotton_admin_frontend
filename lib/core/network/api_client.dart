import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../config/app_config.dart';
import '../exceptions/app_exception.dart';
import '../storage/token_storage.dart';
import 'api_response.dart';
import 'auth_interceptor.dart';
import 'error_interceptor.dart';
import 'service_status_provider.dart';

class ApiClient {
  late final Dio _dio;
  final TokenStorage tokenStorage;
  final void Function()? onSessionExpired;
  final void Function()? onServerReachable;
  final void Function()? onServerUnreachable;

  ApiClient({
    required this.tokenStorage,
    this.onSessionExpired,
    this.onServerReachable,
    this.onServerUnreachable,
  }) {
    _dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        // Avoid forcing upload progress listeners / extra CORS preflights on Web
        sendTimeout: kIsWeb ? null : AppConfig.sendTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );

    // Dedicated Dio instance for refresh calls to avoid recursive loops
    final refreshDio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiBaseUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
      ),
    );

    _dio.interceptors.addAll([
      InterceptorsWrapper(
        onResponse: (response, handler) {
          onServerReachable?.call();
          return handler.next(response);
        },
        onError: (err, handler) {
          if (ServiceStatusNotifier.isConnectivityOrGatewayFailure(err)) {
            onServerUnreachable?.call();
          } else if (err.response != null) {
            onServerReachable?.call();
          }
          return handler.next(err);
        },
      ),
      AuthInterceptor(
        tokenStorage: tokenStorage,
        tokenDio: refreshDio,
        onSessionExpired: onSessionExpired,
      ),
      ErrorInterceptor(),
    ]);
  }

  Dio get rawDio => _dio;

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic) fromJson,
  }) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return ApiResponse.fromJson(response.data as Map<String, dynamic>, fromJson);
    } on DioException catch (e) {
      if (e.error is AppException) throw e.error as AppException;
      throw AppException(e.message ?? 'Failed to execute GET request.');
    }
  }

  Future<ApiResponse<PagedResponse<T>>> getPaged<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic) fromJsonItem,
  }) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (rawData) => PagedResponse.fromJson(rawData as Map<String, dynamic>, fromJsonItem),
      );
    } on DioException catch (e) {
      if (e.error is AppException) throw e.error as AppException;
      throw AppException(e.message ?? 'Failed to execute paginated GET request.');
    }
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
  }) async {
    try {
      final response = await _dio.post(path, data: data, queryParameters: queryParameters);
      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (rawData) => fromJson != null && rawData != null ? fromJson(rawData) : rawData as T,
      );
    } on DioException catch (e) {
      if (e.error is AppException) throw e.error as AppException;
      throw AppException(e.message ?? 'Failed to execute POST request.');
    }
  }

  Future<ApiResponse<T>> put<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
  }) async {
    try {
      final response = await _dio.put(path, data: data, queryParameters: queryParameters);
      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (rawData) => fromJson != null && rawData != null ? fromJson(rawData) : rawData as T,
      );
    } on DioException catch (e) {
      if (e.error is AppException) throw e.error as AppException;
      throw AppException(e.message ?? 'Failed to execute PUT request.');
    }
  }

  Future<ApiResponse<T>> patch<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
  }) async {
    try {
      final response = await _dio.patch(path, data: data, queryParameters: queryParameters);
      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (rawData) => fromJson != null && rawData != null ? fromJson(rawData) : rawData as T,
      );
    } on DioException catch (e) {
      if (e.error is AppException) throw e.error as AppException;
      throw AppException(e.message ?? 'Failed to execute PATCH request.');
    }
  }

  Future<ApiResponse<T>> delete<T>(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    T Function(dynamic)? fromJson,
  }) async {
    try {
      final response = await _dio.delete(path, data: data, queryParameters: queryParameters);
      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (rawData) => fromJson != null && rawData != null ? fromJson(rawData) : rawData as T,
      );
    } on DioException catch (e) {
      if (e.error is AppException) throw e.error as AppException;
      throw AppException(e.message ?? 'Failed to execute DELETE request.');
    }
  }

  Future<ApiResponse<String>> uploadFile({
    required String path,
    required Uint8List fileBytes,
    required String fileName,
    String fieldName = 'file',
    Map<String, dynamic>? additionalFields,
  }) async {
    try {
      final formDataMap = <String, dynamic>{
        fieldName: MultipartFile.fromBytes(fileBytes, filename: fileName),
      };
      if (additionalFields != null) {
        formDataMap.addAll(additionalFields);
      }
      final formData = FormData.fromMap(formDataMap);

      final response = await _dio.post(
        path,
        data: formData,
        options: Options(
          contentType: 'multipart/form-data',
          sendTimeout: const Duration(minutes: 3),
          receiveTimeout: const Duration(minutes: 2),
        ),
      );

      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        (rawData) => (rawData is Map ? (rawData['fileUrl'] ?? rawData['url'] ?? '') : rawData.toString()) as String,
      );
    } on DioException catch (e) {
      if (e.error is AppException) throw e.error as AppException;
      throw AppException(e.message ?? 'File upload failed.');
    }
  }
}
