import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/core/network/service_status_provider.dart';
import 'package:kkvcotton_admin_frontend/core/storage/customer_storage.dart';

import 'package:kkvcotton_admin_frontend/core/storage/preferences_provider.dart';

final customerStorageProvider = Provider<CustomerStorage>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return CustomerStorage(prefs);
});

final customerApiClientProvider = Provider<CustomerApiClient>((ref) {
  final storage = ref.watch(customerStorageProvider);
  return CustomerApiClient(
    storage: storage,
    onServerReachable: () =>
        ref.read(serviceStatusProvider.notifier).reportServerAvailable(),
    onServerUnreachable: () =>
        ref.read(serviceStatusProvider.notifier).reportServerUnreachable(),
  );
});

/// Dedicated REST client for customer requests and public storefront data.
/// Guaranteed not to conflict with or alter admin credentials.
class CustomerApiClient {
  final CustomerStorage storage;
  final void Function()? onServerReachable;
  final void Function()? onServerUnreachable;
  late final Dio _dio;

  CustomerApiClient({
    required this.storage,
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

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final token = storage.getCustomerToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          onServerReachable?.call();
          return handler.next(response);
        },
        onError: (DioException e, handler) {
          if (ServiceStatusNotifier.isConnectivityOrGatewayFailure(e)) {
            onServerUnreachable?.call();
          } else if (e.response != null) {
            onServerReachable?.call();
          }
          return handler.next(e);
        },
      ),
    );
  }

  Dio get rawDio => _dio;

  String _extractDioErrorMessage(DioException e, String fallback) {
    if (e.response?.data is Map<String, dynamic>) {
      final map = e.response!.data as Map<String, dynamic>;
      final msg = map['message']?.toString().trim();
      if (msg != null && msg.isNotEmpty) return msg;
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError) {
      return 'Unable to reach KKV Cotton server (${AppConfig.apiBaseUrl}). Please ensure the backend service is running and reachable.';
    }
    return e.message ?? fallback;
  }

  Future<ApiResponse<T>> get<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic) fromJson,
  }) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        fromJson,
      );
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        return ApiResponse.fromJson(
          e.response!.data as Map<String, dynamic>,
          fromJson,
        );
      }
      return ApiResponse<T>(
        success: false,
        message: _extractDioErrorMessage(e, 'Network connection failed'),
        data: null,
      );
    } catch (e) {
      return ApiResponse<T>(
        success: false,
        message: e.toString(),
        data: null,
      );
    }
  }

  Future<ApiResponse<PagedResponse<T>>> getPaged<T>(
    String path, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic) fromJson,
  }) async {
    try {
      final response = await _dio.get(path, queryParameters: queryParameters);
      final rawData = response.data;
      if (rawData is Map<String, dynamic>) {
        return ApiResponse.fromJson(
          rawData,
          (data) => PagedResponse.fromJson(data as Map<String, dynamic>, fromJson),
        );
      }
      return ApiResponse<PagedResponse<T>>(
        success: false,
        message: 'Invalid server response structure',
        data: null,
      );
    } on DioException catch (e) {
      return ApiResponse<PagedResponse<T>>(
        success: false,
        message: _extractDioErrorMessage(e, 'Failed to load catalog'),
        data: null,
      );
    } catch (e) {
      return ApiResponse<PagedResponse<T>>(
        success: false,
        message: e.toString(),
        data: null,
      );
    }
  }

  Future<ApiResponse<T>> post<T>(
    String path, {
    dynamic data,
    required T Function(dynamic) fromJson,
  }) async {
    try {
      final response = await _dio.post(path, data: data);
      return ApiResponse.fromJson(
        response.data as Map<String, dynamic>,
        fromJson,
      );
    } on DioException catch (e) {
      if (e.response?.data is Map<String, dynamic>) {
        return ApiResponse.fromJson(
          e.response!.data as Map<String, dynamic>,
          fromJson,
        );
      }
      return ApiResponse<T>(
        success: false,
        message: _extractDioErrorMessage(e, 'Network request failed'),
        data: null,
      );
    } catch (e) {
      return ApiResponse<T>(
        success: false,
        message: e.toString(),
        data: null,
      );
    }
  }
}
