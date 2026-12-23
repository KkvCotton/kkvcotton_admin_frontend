import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/repositories/order_repository.dart';

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return OrderRepositoryImpl(apiClient);
});

class OrderFilterState {
  final String search;
  final String? orderStatus;
  final String? paymentStatus;
  final int page;
  final int size;

  const OrderFilterState({
    this.search = '',
    this.orderStatus,
    this.paymentStatus,
    this.page = 0,
    this.size = 10,
  });

  OrderFilterState copyWith({
    String? search,
    String? orderStatus,
    bool clearOrderStatus = false,
    String? paymentStatus,
    bool clearPaymentStatus = false,
    int? page,
    int? size,
  }) {
    return OrderFilterState(
      search: search ?? this.search,
      orderStatus: clearOrderStatus ? null : (orderStatus ?? this.orderStatus),
      paymentStatus:
          clearPaymentStatus ? null : (paymentStatus ?? this.paymentStatus),
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final orderFilterProvider = StateProvider<OrderFilterState>((ref) => const OrderFilterState());

final ordersListProvider = FutureProvider.autoDispose<PagedResponse<OrderModel>>((ref) async {
  final repo = ref.watch(orderRepositoryProvider);
  final filter = ref.watch(orderFilterProvider);
  return repo.getOrders(
    search: filter.search,
    orderStatus: filter.orderStatus,
    paymentStatus: filter.paymentStatus,
    page: filter.page,
    size: filter.size,
  );
});

final orderDetailProvider = FutureProvider.autoDispose.family<OrderModel, int>((ref, id) async {
  final repo = ref.watch(orderRepositoryProvider);
  return repo.getOrderById(id);
});
