import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/data/models/delivery_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/data/repositories/delivery_repository.dart';

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return DeliveryRepositoryImpl(apiClient);
});

class DeliveryFilterState {
  final String search;
  final String? status;
  final int? personnelId;
  final int page;
  final int size;

  const DeliveryFilterState({
    this.search = '',
    this.status,
    this.personnelId,
    this.page = 0,
    this.size = 10,
  });

  DeliveryFilterState copyWith({
    String? search,
    String? status,
    int? personnelId,
    int? page,
    int? size,
  }) {
    return DeliveryFilterState(
      search: search ?? this.search,
      status: status ?? this.status,
      personnelId: personnelId ?? this.personnelId,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final deliveryFilterProvider = StateProvider<DeliveryFilterState>((ref) => const DeliveryFilterState());

final deliveriesListProvider = FutureProvider.autoDispose<PagedResponse<DeliveryModel>>((ref) async {
  final repo = ref.watch(deliveryRepositoryProvider);
  final filter = ref.watch(deliveryFilterProvider);
  return repo.getDeliveries(
    search: filter.search,
    status: filter.status,
    personnelId: filter.personnelId,
    page: filter.page,
    size: filter.size,
  );
});

final deliveryDetailProvider = FutureProvider.autoDispose.family<DeliveryModel, int>((ref, id) async {
  final repo = ref.watch(deliveryRepositoryProvider);
  return repo.getDeliveryById(id);
});

final deliveryPersonnelListProvider = FutureProvider.autoDispose<List<DeliveryPersonModel>>((ref) async {
  final repo = ref.watch(deliveryRepositoryProvider);
  return repo.getAllDeliveryPersonnel();
});
