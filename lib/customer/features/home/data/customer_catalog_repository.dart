import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';

final customerCatalogRepositoryProvider =
    Provider<CustomerCatalogRepository>((ref) {
  final client = ref.watch(customerApiClientProvider);
  return CustomerCatalogRepository(client);
});

class CustomerCatalogRepository {
  final CustomerApiClient _client;

  CustomerCatalogRepository(this._client);

  /// Fetch active banners for hero carousel
  Future<List<CustomerBanner>> getActiveBanners() async {
    final response = await _client.get(
      ApiEndpoints.activeBanners,
      fromJson: (data) {
        if (data is List) {
          return data.map((b) => CustomerBanner.fromJson(b)).toList();
        }
        return <CustomerBanner>[];
      },
    );
    return response.data ?? [];
  }

  /// Fetch categories hierarchy tree
  Future<List<CustomerCategory>> getCategoryTree() async {
    final response = await _client.get(
      ApiEndpoints.categoryTree,
      fromJson: (data) {
        if (data is List) {
          return data.map((c) => CustomerCategory.fromJson(c)).toList();
        }
        return <CustomerCategory>[];
      },
    );
    return response.data ?? [];
  }

  /// Fetch products with search, category and pagination filters
  Future<List<CustomerProduct>> getProducts({
    String? search,
    int? categoryId,
    int page = 0,
    int size = 12,
    String? sort,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'size': size,
      if (search != null && search.isNotEmpty) 'search': search,
      if (categoryId != null && categoryId > 0) 'categoryId': categoryId,
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };

    final response = await _client.getPaged(
      ApiEndpoints.products,
      queryParameters: query,
      fromJson: (item) => CustomerProduct.fromJson(item),
    );

    return response.data?.content ?? [];
  }

  /// Fetch single product details by URL slug
  Future<CustomerProduct?> getProductBySlug(String slug) async {
    final response = await _client.get(
      ApiEndpoints.productBySlug(slug),
      fromJson: (data) => CustomerProduct.fromJson(data),
    );
    return response.data;
  }

  /// Fetch single product details by ID
  Future<CustomerProduct?> getProductById(int id) async {
    final response = await _client.get(
      ApiEndpoints.product(id),
      fromJson: (data) => CustomerProduct.fromJson(data),
    );
    return response.data;
  }
}
