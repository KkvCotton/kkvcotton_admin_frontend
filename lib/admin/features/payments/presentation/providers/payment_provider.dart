import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/data/models/payment_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/data/repositories/payment_repository.dart';

final paymentRepositoryProvider = Provider<PaymentRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return PaymentRepositoryImpl(apiClient);
});

class PaymentFilterState {
  final String search;
  final String? status;
  final int page;
  final int size;

  const PaymentFilterState({
    this.search = '',
    this.status,
    this.page = 0,
    this.size = 10,
  });

  PaymentFilterState copyWith({
    String? search,
    String? status,
    int? page,
    int? size,
  }) {
    return PaymentFilterState(
      search: search ?? this.search,
      status: status ?? this.status,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final paymentFilterProvider = StateProvider<PaymentFilterState>((ref) => const PaymentFilterState());

final paymentsListProvider = FutureProvider.autoDispose<PagedResponse<PaymentModel>>((ref) async {
  final repo = ref.watch(paymentRepositoryProvider);
  final filter = ref.watch(paymentFilterProvider);
  return repo.getPayments(
    search: filter.search,
    status: filter.status,
    page: filter.page,
    size: filter.size,
  );
});

final paymentDetailProvider = FutureProvider.autoDispose.family<PaymentModel, int>((ref, id) async {
  final repo = ref.watch(paymentRepositoryProvider);
  return repo.getPaymentById(id);
});
