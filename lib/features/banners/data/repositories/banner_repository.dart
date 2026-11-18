import 'dart:typed_data';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/features/banners/data/models/banner_model.dart';

abstract class BannerRepository {
  Future<PagedResponse<BannerModel>> getBanners({
    String? search,
    int page = 0,
    int size = 10,
  });

  Future<BannerModel> getBannerById(int id);
  Future<BannerModel> createBanner(Map<String, dynamic> data);
  Future<BannerModel> updateBanner(int id, Map<String, dynamic> data);
  Future<void> deleteBanner(int id);
  Future<BannerModel> toggleBannerStatus(int id, bool active);
  Future<String> uploadBannerImage(Uint8List bytes, String fileName);
}

class BannerRepositoryImpl implements BannerRepository {
  final ApiClient _apiClient;

  BannerRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<BannerModel>> getBanners({
    String? search,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (search != null && search.isNotEmpty) {
      params['search'] = search;
    }

    final response = await _apiClient.getPaged<BannerModel>(
      ApiEndpoints.banners,
      queryParameters: params,
      fromJsonItem: (item) => BannerModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<BannerModel> getBannerById(int id) async {
    final response = await _apiClient.get<BannerModel>(
      ApiEndpoints.banner(id),
      fromJson: (data) => BannerModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<BannerModel> createBanner(Map<String, dynamic> data) async {
    final response = await _apiClient.post<BannerModel>(
      ApiEndpoints.banners,
      data: data,
      fromJson: (res) => BannerModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<BannerModel> updateBanner(int id, Map<String, dynamic> data) async {
    final response = await _apiClient.put<BannerModel>(
      ApiEndpoints.banner(id),
      data: data,
      fromJson: (res) => BannerModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<void> deleteBanner(int id) async {
    await _apiClient.delete<void>(ApiEndpoints.banner(id));
  }

  @override
  Future<BannerModel> toggleBannerStatus(int id, bool active) async {
    final response = await _apiClient.patch<BannerModel>(
      ApiEndpoints.bannerStatus(id),
      queryParameters: {'active': active},
      fromJson: (res) => BannerModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<String> uploadBannerImage(Uint8List bytes, String fileName) async {
    final response = await _apiClient.uploadFile(
      path: ApiEndpoints.fileUpload,
      fileBytes: bytes,
      fileName: fileName,
      additionalFields: {'folder': 'banners'},
    );
    return response.data ?? '';
  }
}
