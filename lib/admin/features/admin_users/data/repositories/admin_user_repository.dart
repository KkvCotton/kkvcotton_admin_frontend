import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/data/models/admin_profile_model.dart';

class SystemRoleModel {
  final int id;
  final String name;
  final String? description;

  const SystemRoleModel({
    required this.id,
    required this.name,
    this.description,
  });

  factory SystemRoleModel.fromJson(Map<String, dynamic> json) {
    return SystemRoleModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      description: json['description'] as String?,
    );
  }
}

abstract class AdminUserRepository {
  Future<PagedResponse<AdminProfileModel>> getAdminUsers({
    String? search,
    int page = 0,
    int size = 10,
  });

  Future<AdminProfileModel> getAdminUserById(int id);
  Future<AdminProfileModel> createAdminUser(Map<String, dynamic> data);
  Future<AdminProfileModel> updateAdminUser(int id, Map<String, dynamic> data);
  Future<AdminProfileModel> toggleAdminStatus(int id, bool active);
  Future<List<SystemRoleModel>> getAllRoles();
}

class AdminUserRepositoryImpl implements AdminUserRepository {
  final ApiClient _apiClient;

  AdminUserRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<AdminProfileModel>> getAdminUsers({
    String? search,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (search != null && search.isNotEmpty) params['search'] = search;

    final response = await _apiClient.getPaged<AdminProfileModel>(
      ApiEndpoints.adminUsers,
      queryParameters: params,
      fromJsonItem: (item) => AdminProfileModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<AdminProfileModel> getAdminUserById(int id) async {
    final response = await _apiClient.get<AdminProfileModel>(
      ApiEndpoints.adminUser(id),
      fromJson: (data) => AdminProfileModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<AdminProfileModel> createAdminUser(Map<String, dynamic> data) async {
    final response = await _apiClient.post<AdminProfileModel>(
      ApiEndpoints.adminUsers,
      data: data,
      fromJson: (res) => AdminProfileModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<AdminProfileModel> updateAdminUser(int id, Map<String, dynamic> data) async {
    final response = await _apiClient.put<AdminProfileModel>(
      ApiEndpoints.adminUser(id),
      data: data,
      fromJson: (res) => AdminProfileModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<AdminProfileModel> toggleAdminStatus(int id, bool active) async {
    final response = await _apiClient.patch<AdminProfileModel>(
      ApiEndpoints.adminUserStatus(id),
      queryParameters: {'active': active},
      fromJson: (res) => AdminProfileModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<List<SystemRoleModel>> getAllRoles() async {
    final response = await _apiClient.get<List<SystemRoleModel>>(
      ApiEndpoints.adminRoles,
      fromJson: (data) => (data as List<dynamic>)
          .map((e) => SystemRoleModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }
}
