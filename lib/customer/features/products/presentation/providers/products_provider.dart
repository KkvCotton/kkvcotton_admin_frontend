import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/data/customer_catalog_repository.dart';
import '../../../../shared/models/customer_models.dart';

class ProductFilterParams {
  final String? search;
  final int? categoryId;
  final String? categorySlug;
  final String? sort;
  final int page;
  final int size;

  const ProductFilterParams({
    this.search,
    this.categoryId,
    this.categorySlug,
    this.sort = 'createdAt,desc',
    this.page = 0,
    this.size = 12,
  });

  ProductFilterParams copyWith({
    String? search,
    int? categoryId,
    String? categorySlug,
    String? sort,
    int? page,
    int? size,
  }) {
    return ProductFilterParams(
      search: search ?? this.search,
      categoryId: categoryId ?? this.categoryId,
      categorySlug: categorySlug ?? this.categorySlug,
      sort: sort ?? this.sort,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProductFilterParams &&
          runtimeType == other.runtimeType &&
          search == other.search &&
          categoryId == other.categoryId &&
          categorySlug == other.categorySlug &&
          sort == other.sort &&
          page == other.page &&
          size == other.size;

  @override
  int get hashCode =>
      search.hashCode ^
      categoryId.hashCode ^
      categorySlug.hashCode ^
      sort.hashCode ^
      page.hashCode ^
      size.hashCode;
}

final customerProductsProvider =
    FutureProvider.family<List<CustomerProduct>, ProductFilterParams>(
        (ref, params) async {
  final repo = ref.watch(customerCatalogRepositoryProvider);

  int? resolvedCategoryId = params.categoryId;
  if (resolvedCategoryId == null &&
      params.categorySlug != null &&
      params.categorySlug!.trim().isNotEmpty) {
    final cat = await repo.getCategoryBySlug(params.categorySlug!.trim());
    if (cat == null || !cat.active) {
      // Category is inactive or not found - customers should not see products from inactive categories
      return <CustomerProduct>[];
    }
    if (cat.id > 0) {
      resolvedCategoryId = cat.id;
    }
  } else if (resolvedCategoryId != null) {
    final activeIds = await repo.getActiveCategoryIds();
    if (!activeIds.contains(resolvedCategoryId)) {
      // Direct category ID requested is inactive - do not show products
      return <CustomerProduct>[];
    }
  }

  final products = await repo.getProducts(
    search: params.search,
    categoryId: resolvedCategoryId,
    categorySlug: params.categorySlug,
    page: params.page,
    size: params.size,
    sort: params.sort,
  );

  // If a category filter was requested, guarantee that only related products are returned
  if ((params.categorySlug != null && params.categorySlug!.trim().isNotEmpty) ||
      resolvedCategoryId != null) {
    final targetSlug = params.categorySlug?.trim().toLowerCase() ?? '';
    String norm(String s) =>
        s.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    final normTarget = norm(targetSlug);

    return products.where((product) {
      // 1. Direct Category ID match
      if (resolvedCategoryId != null && product.categoryId == resolvedCategoryId) {
        return true;
      }
      // 2. Direct Category Slug match
      if (targetSlug.isNotEmpty &&
          product.categorySlug != null &&
          norm(product.categorySlug!) == normTarget) {
        return true;
      }
      // 3. Category Name slug match
      if (normTarget.isNotEmpty) {
        final catNameNorm = norm(product.categoryName);
        if (catNameNorm == normTarget ||
            catNameNorm.contains(normTarget) ||
            normTarget.contains(catNameNorm)) {
          return true;
        }
      }
      // 4. Keyword tokens match in product name
      if (normTarget.isNotEmpty) {
        final tokens = normTarget.split('-').where((t) => t.length >= 4);
        final prodNameNorm = norm(product.name);
        if (tokens.any((t) => prodNameNorm.contains(t))) {
          return true;
        }
      }
      return false;
    }).toList();
  }

  return products;
});

final customerProductDetailProvider =
    FutureProvider.family<CustomerProduct?, String>((ref, slug) async {
  final repo = ref.watch(customerCatalogRepositoryProvider);
  return repo.getProductBySlug(slug);
});
