import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/data/models/category_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/data/repositories/category_repository.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return CategoryRepositoryImpl(apiClient);
});

class CategoryFilterState {
  final String search;
  final String? hierarchy;
  final bool? activeOnly;
  final int page;
  final int size;

  const CategoryFilterState({
    this.search = '',
    this.hierarchy,
    this.activeOnly,
    this.page = 0,
    this.size = 10,
  });

  bool get hasActiveFilters =>
      search.trim().isNotEmpty || hierarchy != null || activeOnly != null;

  CategoryFilterState copyWith({
    String? search,
    String? hierarchy,
    bool clearHierarchy = false,
    bool? activeOnly,
    bool clearActiveOnly = false,
    int? page,
    int? size,
  }) {
    return CategoryFilterState(
      search: search ?? this.search,
      hierarchy: clearHierarchy ? null : (hierarchy ?? this.hierarchy),
      activeOnly: clearActiveOnly ? null : (activeOnly ?? this.activeOnly),
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final categoryFilterProvider =
    StateProvider<CategoryFilterState>((ref) => const CategoryFilterState());

final categoriesListProvider =
    FutureProvider.autoDispose<PagedResponse<CategoryModel>>((ref) async {
  final repo = ref.watch(categoryRepositoryProvider);
  final filter = ref.watch(categoryFilterProvider);
  return repo.getCategories(
    search: filter.search,
    hierarchy: filter.hierarchy,
    activeOnly: filter.activeOnly,
    page: filter.page,
    size: filter.size,
  );
});

final allCategoriesDropdownProvider = FutureProvider.autoDispose<List<CategoryModel>>((ref) async {
  final repo = ref.watch(categoryRepositoryProvider);
  return repo.getAllCategoriesList();
});
