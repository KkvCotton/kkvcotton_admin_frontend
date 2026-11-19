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
  return repo.getProducts(
    search: params.search,
    categoryId: params.categoryId,
    page: params.page,
    size: params.size,
    sort: params.sort,
  );
});

final customerProductDetailProvider =
    FutureProvider.family<CustomerProduct?, String>((ref, slug) async {
  final repo = ref.watch(customerCatalogRepositoryProvider);
  return repo.getProductBySlug(slug);
});
