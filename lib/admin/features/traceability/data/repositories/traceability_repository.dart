import 'dart:typed_data';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';

abstract class TraceabilityRepository {
  Future<TraceabilityOverviewModel> getOverview();

  Future<PagedResponse<CottonLotModel>> getLots({
    String? search,
    String? stage,
    String? certificationType,
    int page = 0,
    int size = 10,
  });

  Future<CottonLotModel> getLotById(int id);
  Future<CottonLotModel> registerLot(Map<String, dynamic> data);
  Future<CottonLotModel> recordStage(int lotId, Map<String, dynamic> data);
  Future<CottonLotModel> updateLot(int lotId, Map<String, dynamic> data);
  Future<void> deleteLot(int lotId);
  Future<String> uploadTraceabilityMedia(Uint8List bytes, String fileName);
}

class TraceabilityRepositoryImpl implements TraceabilityRepository {
  final ApiClient _apiClient;

  TraceabilityRepositoryImpl(this._apiClient);

  @override
  Future<TraceabilityOverviewModel> getOverview() async {
    final response = await _apiClient.get<TraceabilityOverviewModel>(
      ApiEndpoints.traceabilityOverview,
      fromJson: (data) =>
          TraceabilityOverviewModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data ??
        const TraceabilityOverviewModel(
          activeCottonLots: 0,
          distinctFarms: 0,
          farmLocationsSummary: '',
          gotsCertifiedPercent: 0,
          gotsCertifiedCount: 0,
          inProcessingCount: 0,
          finishedQrBatchesCount: 0,
        );
  }

  @override
  Future<PagedResponse<CottonLotModel>> getLots({
    String? search,
    String? stage,
    String? certificationType,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{'page': page, 'size': size};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (stage != null && stage.isNotEmpty) {
      params['stage'] = stage;
    }
    if (certificationType != null && certificationType.isNotEmpty) {
      params['certificationType'] = certificationType;
    }

    final response = await _apiClient.getPaged<CottonLotModel>(
      ApiEndpoints.traceabilityLots,
      queryParameters: params,
      fromJsonItem: (item) =>
          CottonLotModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<CottonLotModel> getLotById(int id) async {
    final response = await _apiClient.get<CottonLotModel>(
      ApiEndpoints.traceabilityLot(id),
      fromJson: (data) =>
          CottonLotModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<CottonLotModel> registerLot(Map<String, dynamic> data) async {
    final response = await _apiClient.post<CottonLotModel>(
      ApiEndpoints.traceabilityLots,
      data: data,
      fromJson: (json) =>
          CottonLotModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<CottonLotModel> recordStage(
    int lotId,
    Map<String, dynamic> data,
  ) async {
    final response = await _apiClient.post<CottonLotModel>(
      ApiEndpoints.traceabilityLotStages(lotId),
      data: data,
      fromJson: (json) =>
          CottonLotModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<CottonLotModel> updateLot(int lotId, Map<String, dynamic> data) async {
    final response = await _apiClient.put<CottonLotModel>(
      ApiEndpoints.traceabilityLot(lotId),
      data: data,
      fromJson: (json) =>
          CottonLotModel.fromJson(json as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<void> deleteLot(int lotId) async {
    await _apiClient.delete<void>(ApiEndpoints.traceabilityLot(lotId));
  }

  @override
  Future<String> uploadTraceabilityMedia(Uint8List bytes, String fileName) async {
    final response = await _apiClient.uploadFile(
      path: ApiEndpoints.fileUpload,
      fileBytes: bytes,
      fileName: fileName,
      additionalFields: {'folder': 'traceability'},
    );
    return response.data ?? '';
  }
}
