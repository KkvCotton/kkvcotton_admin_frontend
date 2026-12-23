import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/providers/product_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/repositories/traceability_repository.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';

final traceabilityRepositoryProvider = Provider<TraceabilityRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return TraceabilityRepositoryImpl(apiClient);
});

class TraceabilityFilterState {
  final String search;
  final String? stage;
  final String? certificationType;
  final int page;
  final int size;

  const TraceabilityFilterState({
    this.search = '',
    this.stage,
    this.certificationType,
    this.page = 0,
    this.size = 10,
  });

  TraceabilityFilterState copyWith({
    String? search,
    String? stage,
    bool clearStage = false,
    String? certificationType,
    bool clearCertification = false,
    int? page,
    int? size,
  }) {
    return TraceabilityFilterState(
      search: search ?? this.search,
      stage: clearStage ? null : (stage ?? this.stage),
      certificationType: clearCertification
          ? null
          : (certificationType ?? this.certificationType),
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final traceabilityFilterProvider = StateProvider<TraceabilityFilterState>(
  (ref) => const TraceabilityFilterState(),
);

final traceabilityOverviewProvider =
    FutureProvider.autoDispose<TraceabilityOverviewModel>((ref) async {
      final repo = ref.watch(traceabilityRepositoryProvider);
      return repo.getOverview();
    });

final cottonLotsListProvider =
    FutureProvider.autoDispose<PagedResponse<CottonLotModel>>((ref) async {
      final repo = ref.watch(traceabilityRepositoryProvider);
      final filter = ref.watch(traceabilityFilterProvider);
      return repo.getLots(
        search: filter.search,
        stage: filter.stage,
        certificationType: filter.certificationType,
        page: filter.page,
        size: filter.size,
      );
    });

final cottonLotDetailProvider =
    FutureProvider.autoDispose.family<CottonLotModel, int>((ref, id) async {
      final repo = ref.watch(traceabilityRepositoryProvider);
      return repo.getLotById(id);
    });

final traceabilityProductOptionsProvider =
    FutureProvider.autoDispose<List<ProductModel>>((ref) async {
      final repo = ref.watch(productRepositoryProvider);
      final paged = await repo.getProducts(page: 0, size: 100);
      return paged.content;
    });
