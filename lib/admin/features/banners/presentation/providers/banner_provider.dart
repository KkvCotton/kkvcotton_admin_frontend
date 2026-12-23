import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/data/models/banner_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/data/repositories/banner_repository.dart';

final bannerRepositoryProvider = Provider<BannerRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return BannerRepositoryImpl(apiClient);
});

class BannerFilterState {
  final String search;
  final String? position;
  final String? statusFilter; // 'ACTIVE', 'SCHEDULED', 'EXPIRED', 'INACTIVE'
  final int page;
  final int size;

  const BannerFilterState({
    this.search = '',
    this.position,
    this.statusFilter,
    this.page = 0,
    this.size = 10,
  });

  BannerFilterState copyWith({
    String? search,
    String? position,
    bool clearPosition = false,
    String? statusFilter,
    bool clearStatusFilter = false,
    int? page,
    int? size,
  }) {
    return BannerFilterState(
      search: search ?? this.search,
      position: clearPosition ? null : (position ?? this.position),
      statusFilter:
          clearStatusFilter ? null : (statusFilter ?? this.statusFilter),
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final bannerFilterProvider =
    StateProvider<BannerFilterState>((ref) => const BannerFilterState());

final bannersListProvider =
    FutureProvider.autoDispose<PagedResponse<BannerModel>>((ref) async {
  final repo = ref.watch(bannerRepositoryProvider);
  final filter = ref.watch(bannerFilterProvider);

  bool? activeOnly;
  if (filter.statusFilter == 'INACTIVE') {
    activeOnly = false;
  } else if (filter.statusFilter == 'ACTIVE' ||
      filter.statusFilter == 'SCHEDULED' ||
      filter.statusFilter == 'EXPIRED') {
    activeOnly = true;
  }

  final paged = await repo.getBanners(
    search: filter.search,
    position: filter.position,
    activeOnly: activeOnly,
    page: filter.page,
    size: filter.size,
  );

  if (filter.statusFilter != null) {
    final filtered = paged.content
        .where((b) => b.computedStatus == filter.statusFilter)
        .toList();
    return PagedResponse<BannerModel>(
      content: filtered,
      page: paged.page,
      size: paged.size,
      totalElements: filtered.length,
      totalPages: paged.totalPages,
      first: paged.first,
      last: paged.last,
    );
  }

  return paged;
});
