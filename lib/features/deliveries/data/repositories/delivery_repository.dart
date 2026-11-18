import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/features/deliveries/data/models/delivery_model.dart';

abstract class DeliveryRepository {
  Future<PagedResponse<DeliveryModel>> getDeliveries({
    String? search,
    String? status,
    int? personnelId,
    int page = 0,
    int size = 10,
  });

  Future<DeliveryModel> getDeliveryById(int id);
  Future<DeliveryModel> assignDelivery(int id, {
    required int deliveryPersonId,
    DateTime? expectedDate,
  });
  Future<DeliveryModel> updateDeliveryStatus(int id, {
    required String newStatus,
    String? locationNotes,
    String? failureReason,
  });
  Future<List<DeliveryPersonModel>> getAllDeliveryPersonnel();
}

class DeliveryRepositoryImpl implements DeliveryRepository {
  final ApiClient _apiClient;

  DeliveryRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<DeliveryModel>> getDeliveries({
    String? search,
    String? status,
    int? personnelId,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (personnelId != null) params['personnelId'] = personnelId;

    final response = await _apiClient.getPaged<DeliveryModel>(
      ApiEndpoints.deliveries,
      queryParameters: params,
      fromJsonItem: (item) => DeliveryModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<DeliveryModel> getDeliveryById(int id) async {
    final response = await _apiClient.get<DeliveryModel>(
      ApiEndpoints.delivery(id),
      fromJson: (data) => DeliveryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<DeliveryModel> assignDelivery(int id, {
    required int deliveryPersonId,
    DateTime? expectedDate,
  }) async {
    final response = await _apiClient.post<DeliveryModel>(
      ApiEndpoints.assignDelivery(id),
      data: {
        'deliveryPersonId': deliveryPersonId,
        'expectedDate': expectedDate?.toIso8601String(),
      },
      fromJson: (data) => DeliveryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<DeliveryModel> updateDeliveryStatus(int id, {
    required String newStatus,
    String? locationNotes,
    String? failureReason,
  }) async {
    final response = await _apiClient.patch<DeliveryModel>(
      ApiEndpoints.deliveryStatus(id),
      data: {
        'status': newStatus,
        'locationNotes': locationNotes,
        'failureReason': failureReason,
      },
      fromJson: (data) => DeliveryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<List<DeliveryPersonModel>> getAllDeliveryPersonnel() async {
    final response = await _apiClient.get<List<DeliveryPersonModel>>(
      ApiEndpoints.deliveryPersonnel,
      fromJson: (data) => (data as List<dynamic>)
          .map((e) => DeliveryPersonModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }
}
