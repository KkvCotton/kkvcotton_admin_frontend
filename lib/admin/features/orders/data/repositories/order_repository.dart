import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';

abstract class OrderRepository {
  Future<PagedResponse<OrderModel>> getOrders({
    String? search,
    String? orderStatus,
    String? paymentStatus,
    int page = 0,
    int size = 10,
  });

  Future<OrderModel> getOrderById(int id);
  Future<OrderModel> getOrderByNumber(String orderNumber);
  Future<PagedResponse<OrderModel>> getCustomerOrders(int customerId, {int page = 0, int size = 10});
  Future<OrderModel> updateOrderStatus(int id, {
    required String newStatus,
    String? comment,
    String? trackingNumber,
  });
  Future<OrderModel> cancelOrder(int id, {required String reason});
  Future<List<OrderStatusHistoryModel>> getOrderTimeline(int id);
}

class OrderRepositoryImpl implements OrderRepository {
  final ApiClient _apiClient;

  OrderRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<OrderModel>> getOrders({
    String? search,
    String? orderStatus,
    String? paymentStatus,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (orderStatus != null && orderStatus.isNotEmpty) params['orderStatus'] = orderStatus;
    if (paymentStatus != null && paymentStatus.isNotEmpty) params['paymentStatus'] = paymentStatus;

    final response = await _apiClient.getPaged<OrderModel>(
      ApiEndpoints.orders,
      queryParameters: params,
      fromJsonItem: (item) => OrderModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<OrderModel> getOrderById(int id) async {
    final response = await _apiClient.get<OrderModel>(
      ApiEndpoints.order(id),
      fromJson: (data) => OrderModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<OrderModel> getOrderByNumber(String orderNumber) async {
    final response = await _apiClient.get<OrderModel>(
      ApiEndpoints.orderByNumber(orderNumber),
      fromJson: (data) => OrderModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<PagedResponse<OrderModel>> getCustomerOrders(int customerId, {int page = 0, int size = 10}) async {
    final response = await _apiClient.getPaged<OrderModel>(
      ApiEndpoints.ordersByCustomer(customerId),
      queryParameters: {'page': page, 'size': size},
      fromJsonItem: (item) => OrderModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<OrderModel> updateOrderStatus(int id, {
    required String newStatus,
    String? comment,
    String? trackingNumber,
  }) async {
    final payload = <String, dynamic>{
      'status': newStatus,
      if (comment != null && comment.trim().isNotEmpty) 'comment': comment.trim(),
      if (trackingNumber != null && trackingNumber.trim().isNotEmpty)
        'trackingNumber': trackingNumber.trim(),
    };
    final response = await _apiClient.patch<OrderModel>(
      ApiEndpoints.orderStatus(id),
      data: payload,
      fromJson: (res) => OrderModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<OrderModel> cancelOrder(int id, {required String reason}) async {
    final response = await _apiClient.post<OrderModel>(
      ApiEndpoints.cancelOrder(id),
      data: {'reason': reason},
      fromJson: (res) => OrderModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<List<OrderStatusHistoryModel>> getOrderTimeline(int id) async {
    final order = await getOrderById(id);
    return order.statusHistory;
  }
}
