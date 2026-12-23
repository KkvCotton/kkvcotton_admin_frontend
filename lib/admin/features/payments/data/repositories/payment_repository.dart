import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/data/models/payment_model.dart';

abstract class PaymentRepository {
  Future<PagedResponse<PaymentModel>> getPayments({
    String? search,
    String? status,
    int page = 0,
    int size = 10,
  });

  Future<PaymentModel> getPaymentById(int id);
  Future<PaymentModel> reverifyPayment(int id);
  Future<List<PaymentModel>> getPaymentsForOrder(int orderId);
  Future<RefundModel> initiateRefund({
    required int paymentId,
    required int orderId,
    required double amount,
    required String reason,
    String speed = 'normal',
    String? internalNote,
  });
  Future<List<RefundModel>> getRefundsForOrder(int orderId);
  Future<PagedResponse<RefundModel>> getAllRefunds({
    String? status,
    int page = 0,
    int size = 10,
  });
  Future<Map<String, dynamic>> checkRefundEligibility(int orderId);
}

class PaymentRepositoryImpl implements PaymentRepository {
  final ApiClient _apiClient;

  PaymentRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<PaymentModel>> getPayments({
    String? search,
    String? status,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (status != null && status.isNotEmpty) params['status'] = status;

    final response = await _apiClient.getPaged<PaymentModel>(
      ApiEndpoints.payments,
      queryParameters: params,
      fromJsonItem: (item) => PaymentModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<PaymentModel> getPaymentById(int id) async {
    final response = await _apiClient.get<PaymentModel>(
      ApiEndpoints.payment(id),
      fromJson: (data) => PaymentModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<PaymentModel> reverifyPayment(int id) async {
    final response = await _apiClient.post<PaymentModel>(
      ApiEndpoints.reverifyPayment(id),
      fromJson: (data) => PaymentModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<List<PaymentModel>> getPaymentsForOrder(int orderId) async {
    final response = await _apiClient.get<List<PaymentModel>>(
      ApiEndpoints.paymentsForOrder(orderId),
      fromJson: (data) => (data as List<dynamic>)
          .map((e) => PaymentModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  @override
  Future<RefundModel> initiateRefund({
    required int paymentId,
    required int orderId,
    required double amount,
    required String reason,
    String speed = 'normal',
    String? internalNote,
  }) async {
    final response = await _apiClient.post<RefundModel>(
      ApiEndpoints.refunds,
      data: {
        'paymentId': paymentId,
        'amount': amount,
        'reason': reason,
        'speed': speed,
        if (internalNote != null && internalNote.trim().isNotEmpty)
          'internalNote': internalNote.trim(),
      },
      fromJson: (data) => RefundModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<List<RefundModel>> getRefundsForOrder(int orderId) async {
    final response = await _apiClient.get<List<RefundModel>>(
      ApiEndpoints.refundsForOrder(orderId),
      fromJson: (data) => (data as List<dynamic>)
          .map((e) => RefundModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }

  @override
  Future<PagedResponse<RefundModel>> getAllRefunds({
    String? status,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (status != null && status.isNotEmpty) params['status'] = status;

    final response = await _apiClient.getPaged<RefundModel>(
      ApiEndpoints.refunds,
      queryParameters: params,
      fromJsonItem: (item) => RefundModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<Map<String, dynamic>> checkRefundEligibility(int orderId) async {
    final refunds = await getRefundsForOrder(orderId);
    return {
      'orderId': orderId,
      'totalRefundsCount': refunds.length,
      'refunds': refunds,
    };
  }
}
