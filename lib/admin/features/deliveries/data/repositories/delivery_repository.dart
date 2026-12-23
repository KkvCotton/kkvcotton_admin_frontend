import 'dart:typed_data';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/data/models/delivery_model.dart';

abstract class DeliveryRepository {
  Future<PagedResponse<DeliveryModel>> getDeliveries({
    String? search,
    String? status,
    int? personnelId,
    int page = 0,
    int size = 10,
  });

  Future<DeliveryModel> getDeliveryById(int id);
  Future<DeliveryModel> getDeliveryByOrderId(int orderId);
  Future<DeliveryModel> getDeliveryByTracking(String trackingNumber);
  Future<DeliveryModel> assignDelivery(int id, {
    required int deliveryPersonId,
    DateTime? expectedDate,
    int? orderId,
  });
  Future<DeliveryModel> reassignDelivery(int id, {
    required int deliveryPersonId,
    String? notes,
  });
  Future<DeliveryModel> updateDeliveryStatus(int id, {
    required String newStatus,
    String? locationNotes,
    String? failureReason,
    String? proofOfDeliveryUrl,
  });
  Future<String> uploadProofOfDelivery(Uint8List bytes, String fileName);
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
    if (personnelId != null) params['deliveryPersonId'] = personnelId;

    final response = await _apiClient.getPaged<DeliveryModel>(
      ApiEndpoints.delivery,
      queryParameters: params,
      fromJsonItem: (item) => DeliveryModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<DeliveryModel> getDeliveryById(int id) async {
    final response = await _apiClient.get<DeliveryModel>(
      ApiEndpoints.deliveryById(id),
      fromJson: (data) => DeliveryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<DeliveryModel> getDeliveryByOrderId(int orderId) async {
    final response = await _apiClient.get<DeliveryModel>(
      ApiEndpoints.deliveryByOrder(orderId),
      fromJson: (data) => DeliveryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<DeliveryModel> getDeliveryByTracking(String trackingNumber) async {
    final response = await _apiClient.get<DeliveryModel>(
      ApiEndpoints.deliveryByTracking(trackingNumber),
      fromJson: (data) => DeliveryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<DeliveryModel> assignDelivery(int id, {
    required int deliveryPersonId,
    DateTime? expectedDate,
    int? orderId,
  }) async {
    final response = await _apiClient.post<DeliveryModel>(
      ApiEndpoints.assignDelivery,
      data: {
        'orderId': orderId ?? id,
        'deliveryPersonId': deliveryPersonId,
        'expectedDeliveryDate': expectedDate?.toIso8601String(),
      },
      fromJson: (data) => DeliveryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<DeliveryModel> reassignDelivery(int id, {
    required int deliveryPersonId,
    String? notes,
  }) async {
    final response = await _apiClient.patch<DeliveryModel>(
      ApiEndpoints.deliveryReassign(id),
      data: {
        'deliveryPersonId': deliveryPersonId,
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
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
    String? proofOfDeliveryUrl,
  }) async {
    final response = await _apiClient.patch<DeliveryModel>(
      ApiEndpoints.deliveryStatus(id),
      data: {
        'status': newStatus,
        'locationNotes': locationNotes,
        'failureReason': failureReason,
        'proofOfDeliveryUrl': proofOfDeliveryUrl,
      },
      fromJson: (data) => DeliveryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<String> uploadProofOfDelivery(Uint8List bytes, String fileName) async {
    final response = await _apiClient.uploadFile(
      path: ApiEndpoints.fileUpload,
      fileBytes: bytes,
      fileName: fileName,
      additionalFields: {'folder': 'deliveries'},
    );
    return response.data ?? '';
  }

  @override
  Future<List<DeliveryPersonModel>> getAllDeliveryPersonnel() async {
    final response = await _apiClient.get<List<DeliveryPersonModel>>(
      ApiEndpoints.deliveryPersonnelActive,
      fromJson: (data) => (data as List<dynamic>)
          .map((e) => DeliveryPersonModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }
}
