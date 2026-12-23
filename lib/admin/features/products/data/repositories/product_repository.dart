import 'dart:typed_data';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';

abstract class ProductRepository {
  Future<PagedResponse<ProductModel>> getProducts({
    String? search,
    int? categoryId,
    String? status,
    String? stockFilter,
    int page = 0,
    int size = 10,
  });

  Future<ProductModel> getProductById(int id);
  Future<ProductModel> getProductBySlug(String slug);
  Future<ProductModel> getProductBySku(String sku);
  Future<ProductModel> createProduct(Map<String, dynamic> data);
  Future<ProductModel> updateProduct(int id, Map<String, dynamic> data);
  Future<void> deleteProduct(int id);
  Future<void> permanentlyDeleteProduct(int id);
  Future<ProductDependenciesModel> getProductDependencies(int id);
  Future<ProductModel> toggleProductStatus(int id, String status);
  Future<void> updateBulkStatus(List<int> productIds, String status);
  Future<void> adjustInventory(int id, {
    required int quantityChange,
    required String reason,
    int? variantId,
  });
  Future<PagedResponse<ProductModel>> getLowStockProducts({int page = 0, int size = 10});
  Future<String> uploadProductImage(Uint8List bytes, String fileName);
}

class ProductRepositoryImpl implements ProductRepository {
  final ApiClient _apiClient;

  ProductRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<ProductModel>> getProducts({
    String? search,
    int? categoryId,
    String? status,
    String? stockFilter,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (search != null && search.isNotEmpty) params['search'] = search;
    if (categoryId != null) params['categoryId'] = categoryId;
    if (status != null && status.isNotEmpty) params['status'] = status;
    if (stockFilter == 'IN_STOCK') {
      params['inStockOnly'] = true;
    } else if (stockFilter == 'LOW_STOCK') {
      params['lowStockOnly'] = true;
    } else if (stockFilter == 'OUT_OF_STOCK') {
      params['inStockOnly'] = false;
    }

    final response = await _apiClient.getPaged<ProductModel>(
      ApiEndpoints.products,
      queryParameters: params,
      fromJsonItem: (item) => ProductModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<ProductModel> getProductById(int id) async {
    final response = await _apiClient.get<ProductModel>(
      ApiEndpoints.product(id),
      fromJson: (data) => ProductModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<ProductModel> getProductBySlug(String slug) async {
    final response = await _apiClient.get<ProductModel>(
      ApiEndpoints.productBySlug(slug),
      fromJson: (data) => ProductModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<ProductModel> getProductBySku(String sku) async {
    final response = await _apiClient.get<ProductModel>(
      ApiEndpoints.productBySku(sku),
      fromJson: (data) => ProductModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<ProductModel> createProduct(Map<String, dynamic> data) async {
    final response = await _apiClient.post<ProductModel>(
      ApiEndpoints.products,
      data: data,
      fromJson: (res) => ProductModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<ProductModel> updateProduct(int id, Map<String, dynamic> data) async {
    final response = await _apiClient.put<ProductModel>(
      ApiEndpoints.product(id),
      data: data,
      fromJson: (res) => ProductModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<void> deleteProduct(int id) async {
    await _apiClient.delete<void>(ApiEndpoints.product(id));
  }

  @override
  Future<void> permanentlyDeleteProduct(int id) async {
    await _apiClient.delete<void>(ApiEndpoints.productPermanentDelete(id));
  }

  @override
  Future<ProductDependenciesModel> getProductDependencies(int id) async {
    final response = await _apiClient.get<ProductDependenciesModel>(
      ApiEndpoints.productDependencies(id),
      fromJson: (data) =>
          ProductDependenciesModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<ProductModel> toggleProductStatus(int id, String status) async {
    final response = await _apiClient.put<ProductModel>(
      ApiEndpoints.product(id),
      data: {'status': status},
      fromJson: (res) => ProductModel.fromJson(res as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<void> updateBulkStatus(List<int> productIds, String status) async {
    await _apiClient.patch<void>(
      ApiEndpoints.productBulkStatus,
      data: {
        'productIds': productIds,
        'status': status,
      },
    );
  }

  @override
  Future<void> adjustInventory(int id, {
    required int quantityChange,
    required String reason,
    int? variantId,
  }) async {
    await _apiClient.post<void>(
      ApiEndpoints.inventoryAdjust,
      data: {
        'productId': id,
        'variantId': ?variantId,
        'quantityChanged': quantityChange,
        'transactionType': quantityChange >= 0 ? 'RESTOCK' : 'MANUAL_ADJUSTMENT',
        'reason': reason,
      },
    );
  }

  @override
  Future<PagedResponse<ProductModel>> getLowStockProducts({int page = 0, int size = 10}) async {
    final response = await _apiClient.getPaged<ProductModel>(
      ApiEndpoints.inventoryLowStock,
      queryParameters: {'page': page, 'size': size},
      fromJsonItem: (item) => ProductModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }

  @override
  Future<String> uploadProductImage(Uint8List bytes, String fileName) async {
    final response = await _apiClient.uploadFile(
      path: ApiEndpoints.fileUpload,
      fileBytes: bytes,
      fileName: fileName,
      additionalFields: {'folder': 'products'},
    );
    return response.data ?? '';
  }
}
