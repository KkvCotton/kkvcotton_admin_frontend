import 'dart:typed_data';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/data/models/category_model.dart';

abstract class CategoryRepository {
  Future<PagedResponse<CategoryModel>> getCategories({
    String? search,
    String? hierarchy,
    bool? activeOnly,
    int page = 0,
    int size = 10,
  });

  Future<List<CategoryModel>> getAllCategoriesList();
  Future<List<CategoryModel>> getCategoryTree();
  Future<CategoryModel> getCategoryById(int id);
  Future<CategoryModel> getCategoryBySlug(String slug);
  Future<CategoryModel> createCategory(Map<String, dynamic> data);
  Future<CategoryModel> updateCategory(int id, Map<String, dynamic> data);
  Future<void> deleteCategory(int id);
  Future<CategoryModel> toggleCategoryStatus(int id, bool active);
  Future<String> uploadCategoryImage(Uint8List bytes, String fileName);
}

class CategoryRepositoryImpl implements CategoryRepository {
  final ApiClient _apiClient;

  CategoryRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<CategoryModel>> getCategories({
    String? search,
    String? hierarchy,
    bool? activeOnly,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (hierarchy != null && hierarchy.isNotEmpty) {
      params['hierarchy'] = hierarchy;
    }
    if (activeOnly != null) {
      params['activeOnly'] = activeOnly;
    }

    final response = await _apiClient.getPaged<CategoryModel>(
      ApiEndpoints.categories,
      queryParameters: params,
      fromJsonItem: (item) => CategoryModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<List<CategoryModel>> getAllCategoriesList() async {
    final response = await _apiClient.get<List<CategoryModel>>(
      ApiEndpoints.categories,
      queryParameters: {'size': 100},
      fromJson: (data) {
        if (data is Map && data.containsKey('content')) {
          return (data['content'] as List<dynamic>)
              .map((e) => CategoryModel.fromJson(e as Map<String, dynamic>))
              .toList();
        } else if (data is List) {
          return data.map((e) => CategoryModel.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      },
    );
    return response.data ?? [];
  }

  @override
  Future<List<CategoryModel>> getCategoryTree() async {
    final response = await _apiClient.get<List<CategoryModel>>(
      ApiEndpoints.categoryTree,
      fromJson: (data) {
        if (data is List) {
          return data.map((e) => CategoryModel.fromJson(e as Map<String, dynamic>)).toList();
        }
        return [];
      },
    );
    return response.data ?? [];
  }

  @override
  Future<CategoryModel> getCategoryById(int id) async {
    final response = await _apiClient.get<CategoryModel>(
      ApiEndpoints.category(id),
      fromJson: (data) => CategoryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<CategoryModel> getCategoryBySlug(String slug) async {
    final response = await _apiClient.get<CategoryModel>(
      ApiEndpoints.categoryBySlug(slug),
      fromJson: (data) => CategoryModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<CategoryModel> createCategory(Map<String, dynamic> data) async {
    final response = await _apiClient.post<CategoryModel>(
      ApiEndpoints.categories,
      data: data,
      fromJson: (res) => CategoryModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<CategoryModel> updateCategory(int id, Map<String, dynamic> data) async {
    final response = await _apiClient.put<CategoryModel>(
      ApiEndpoints.category(id),
      data: data,
      fromJson: (res) => CategoryModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<void> deleteCategory(int id) async {
    await _apiClient.delete<void>(ApiEndpoints.category(id));
  }

  @override
  Future<CategoryModel> toggleCategoryStatus(int id, bool active) async {
    final response = await _apiClient.patch<CategoryModel>(
      ApiEndpoints.categoryStatus(id),
      queryParameters: {'active': active},
      fromJson: (res) => CategoryModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<String> uploadCategoryImage(Uint8List bytes, String fileName) async {
    final response = await _apiClient.uploadFile(
      path: ApiEndpoints.fileUpload,
      fileBytes: bytes,
      fileName: fileName,
      additionalFields: {'folder': 'categories'},
    );
    return response.data ?? '';
  }
}
