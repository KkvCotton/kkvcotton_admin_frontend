import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';

OrderModel? findOrderByParam(List<OrderModel> orders, String param) {
  for (final candidate in orders) {
    if (candidate.id.toString() == param || candidate.orderNumber == param) {
      return candidate;
    }
  }
  return null;
}

Map<int, CustomerProduct> buildCatalogProductMap(
  List<CustomerProduct>? products,
) {
  if (products == null || products.isEmpty) return const {};
  return {for (final p in products) p.id: p};
}

String resolveEffectiveOrderStatus(OrderModel order) {
  if (order.deliveryStatus != null &&
      order.deliveryStatus!.trim().isNotEmpty) {
    return order.deliveryStatus!.trim().toUpperCase();
  }
  return order.orderStatus.trim().toUpperCase();
}

String formatOrderStatusLabel(String status) {
  return status
      .split('_')
      .where((s) => s.isNotEmpty)
      .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
      .join(' ');
}
