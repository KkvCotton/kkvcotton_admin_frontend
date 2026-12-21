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

  /// Fetch all active categories for customer browsing (both root categories and subcategories)
  Future<List<CustomerCategory>> getAllCategories() async {
    // 1. First attempt: fetch complete flat list of all active categories from /categories endpoint
    try {
      final response = await _client.getPaged(
        ApiEndpoints.categories,
        queryParameters: {
          'activeOnly': true,
          'size': 100,
          'sortBy': 'displayOrder',
          'sortDir': 'asc',
        },
        fromJson: (item) => CustomerCategory.fromJson(item),
      );
      final list = response.data?.content ?? [];
      if (list.isNotEmpty) {
        return list.where((c) => c.active).toList();
      }
    } catch (_) {}

    // 2. Fallback: fetch from /categories/tree and flatten all levels (root + all subcategories)
    try {
      final response = await _client.get(
        ApiEndpoints.categoryTree,
        fromJson: (data) {
          if (data is List) {
            return data.map((c) => CustomerCategory.fromJson(c)).toList();
          }
          return <CustomerCategory>[];
        },
      );
      final rawTree = response.data ?? [];
      if (rawTree.isNotEmpty) {
        final List<CustomerCategory> flattened = [];
        final Set<int> seenIds = {};

        void traverse(CustomerCategory cat) {
          if (cat.active && !seenIds.contains(cat.id)) {
            seenIds.add(cat.id);
            flattened.add(cat);
          }
          for (final child in cat.children) {
            traverse(child);
          }
        }

        for (final root in rawTree) {
          traverse(root);
        }
        return flattened;
      }
    } catch (_) {}

    return [];
  }

  List<CustomerCategory>? _cachedActiveCategories;
  DateTime? _lastCategoriesFetch;

  /// Fetch active category IDs with 30s cache
  Future<Set<int>> getActiveCategoryIds() async {
    final now = DateTime.now();
    if (_cachedActiveCategories != null &&
        _lastCategoriesFetch != null &&
        now.difference(_lastCategoriesFetch!) < const Duration(seconds: 30)) {
      return _cachedActiveCategories!.where((c) => c.active).map((c) => c.id).toSet();
    }
    final cats = await getAllCategories();
    _cachedActiveCategories = cats;
    _lastCategoriesFetch = now;
    return cats.where((c) => c.active).map((c) => c.id).toSet();
  }

  /// Fetch categories hierarchy tree (returns all active categories)
  Future<List<CustomerCategory>> getCategoryTree() async {
    return getAllCategories();
  }

  /// Fetch single category details by URL slug (active only for customer storefront)
  Future<CustomerCategory?> getCategoryBySlug(String slug) async {
    try {
      final response = await _client.get(
        ApiEndpoints.categoryBySlug(slug),
        fromJson: (data) => CustomerCategory.fromJson(data),
      );
      final cat = response.data;
      if (cat != null && !cat.active) {
        // Inactive categories must not be exposed to customers
        return null;
      }
      return cat;
    } catch (_) {
      return null;
    }
  }

  /// Fetch products with search, category and pagination filters
  Future<List<CustomerProduct>> getProducts({
    String? search,
    int? categoryId,
    String? categorySlug,
    int page = 0,
    int size = 12,
    String? sort,
  }) async {
    final query = <String, dynamic>{
      'page': page,
      'size': size,
      'status': 'ACTIVE',
      'activeCategoryOnly': true,
      if (search != null && search.isNotEmpty) 'search': search,
      if (categoryId != null && categoryId > 0) 'categoryId': categoryId,
      if (categorySlug != null && categorySlug.isNotEmpty) 'categorySlug': categorySlug,
      if (sort != null && sort.isNotEmpty) 'sort': sort,
    };

    final response = await _client.getPaged(
      ApiEndpoints.products,
      queryParameters: query,
      fromJson: (item) => CustomerProduct.fromJson(item),
    );

    final rawProducts = response.data?.content ?? [];
    if (rawProducts.isEmpty) return [];

    // Filter out products belonging to inactive categories
    final activeCategoryIds = await getActiveCategoryIds();
    return rawProducts.where((product) {
      if (product.categoryId != null && product.categoryId! > 0) {
        return activeCategoryIds.contains(product.categoryId);
      }
      return true;
    }).toList();
  }

  /// Fetch single product details by URL slug
  Future<CustomerProduct?> getProductBySlug(String slug) async {
    final response = await _client.get(
      ApiEndpoints.productBySlug(slug),
      fromJson: (data) => CustomerProduct.fromJson(data),
    );
    final product = response.data;
    if (product == null) return null;

    // Inactive category products must not be exposed to customers
    if (product.categoryId != null && product.categoryId! > 0) {
      final activeCategoryIds = await getActiveCategoryIds();
      if (!activeCategoryIds.contains(product.categoryId)) {
        return null;
      }
    }
    return product;
  }

  /// Fetch single product details by ID
  Future<CustomerProduct?> getProductById(int id) async {
    final response = await _client.get(
      ApiEndpoints.product(id),
      fromJson: (data) => CustomerProduct.fromJson(data),
    );
    final product = response.data;
    if (product == null) return null;

    // Inactive category products must not be exposed to customers
    if (product.categoryId != null && product.categoryId! > 0) {
      final activeCategoryIds = await getActiveCategoryIds();
      if (!activeCategoryIds.contains(product.categoryId)) {
        return null;
      }
    }
    return product;
  }

  /// Fetch verified public QR Cotton Passport by lot code, SKU, or latest active batch
  Future<CustomerCottonLotPassport?> getTraceabilityPassport({
    String? query,
  }) async {
    final trimmed = query?.trim();
    final response = await _client.get(
      ApiEndpoints.customerTraceabilityPassport,
      queryParameters: (trimmed != null && trimmed.isNotEmpty)
          ? {'query': trimmed}
          : null,
      fromJson: (data) => CustomerCottonLotPassport.fromJson(data),
    );
    return response.data;
  }
}
