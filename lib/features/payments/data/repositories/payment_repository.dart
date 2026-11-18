import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/features/payments/data/models/payment_model.dart';

abstract class PaymentRepository {
  Future<PagedResponse<PaymentModel>> getPayments({
    String? search,
    String? status,
    int page = 0,
    int size = 10,
  });

  Future<PaymentModel> getPaymentById(int id);
  Future<RefundModel> initiateRefund({
    required int paymentId,
    required int orderId,
    required double amount,
    required String reason,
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
  Future<RefundModel> initiateRefund({
    required int paymentId,
    required int orderId,
    required double amount,
    required String reason,
  }) async {
    final response = await _apiClient.post<RefundModel>(
      ApiEndpoints.refunds,
      data: {
        'paymentId': paymentId,
        'orderId': orderId,
        'amount': amount,
        'reason': reason,
      },
      fromJson: (data) => RefundModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<Map<String, dynamic>> checkRefundEligibility(int orderId) async {
    final response = await _apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.refundEligibility(orderId),
      fromJson: (data) => data as Map<String, dynamic>,
    );
    return response.data ?? {};
  }
}
