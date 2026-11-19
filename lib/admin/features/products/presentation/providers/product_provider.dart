import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/repositories/product_repository.dart';

final productRepositoryProvider = Provider<ProductRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return ProductRepositoryImpl(apiClient);
});

class ProductFilterState {
  final String search;
  final int? categoryId;
  final String? status;
  final bool? lowStock;
  final int page;
  final int size;

  const ProductFilterState({
    this.search = '',
    this.categoryId,
    this.status,
    this.lowStock,
    this.page = 0,
    this.size = 10,
  });

  ProductFilterState copyWith({
    String? search,
    int? categoryId,
    String? status,
    bool? lowStock,
    int? page,
    int? size,
  }) {
    return ProductFilterState(
      search: search ?? this.search,
      categoryId: categoryId ?? this.categoryId,
      status: status ?? this.status,
      lowStock: lowStock ?? this.lowStock,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final productFilterProvider = StateProvider<ProductFilterState>((ref) => const ProductFilterState());

final productsListProvider = FutureProvider.autoDispose<PagedResponse<ProductModel>>((ref) async {
  final repo = ref.watch(productRepositoryProvider);
  final filter = ref.watch(productFilterProvider);
  return repo.getProducts(
    search: filter.search,
    categoryId: filter.categoryId,
    status: filter.status,
    lowStock: filter.lowStock,
    page: filter.page,
    size: filter.size,
  );
});
