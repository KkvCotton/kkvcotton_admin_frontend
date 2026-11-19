import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/customers/data/models/customer_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/customers/data/repositories/customer_repository.dart';

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return CustomerRepositoryImpl(apiClient);
});

class CustomerFilterState {
  final String search;
  final int page;
  final int size;

  const CustomerFilterState({
    this.search = '',
    this.page = 0,
    this.size = 10,
  });

  CustomerFilterState copyWith({
    String? search,
    int? page,
    int? size,
  }) {
    return CustomerFilterState(
      search: search ?? this.search,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final customerFilterProvider = StateProvider<CustomerFilterState>((ref) => const CustomerFilterState());

final customersListProvider = FutureProvider.autoDispose<PagedResponse<CustomerModel>>((ref) async {
  final repo = ref.watch(customerRepositoryProvider);
  final filter = ref.watch(customerFilterProvider);
  return repo.getCustomers(
    search: filter.search,
    page: filter.page,
    size: filter.size,
  );
});

final customerDetailProvider = FutureProvider.autoDispose.family<CustomerModel, int>((ref, id) async {
  final repo = ref.watch(customerRepositoryProvider);
  return repo.getCustomerById(id);
});
