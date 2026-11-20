class DashboardMetricsModel {
  final int totalCustomers;
  final int activeCustomers;
  final int totalProducts;
  final int activeCategories;
  final int totalOrders;
  final int pendingOrders;
  final int confirmedOrders;
  final int deliveredOrders;
  final int cancelledOrders;
  final double totalRevenue;
  final double totalRefunded;
  final int pendingDeliveries;
  final int completedDeliveries;
  final int lowStockProducts;

  const DashboardMetricsModel({
    required this.totalCustomers,
    required this.activeCustomers,
    required this.totalProducts,
    required this.activeCategories,
    required this.totalOrders,
    required this.pendingOrders,
    required this.confirmedOrders,
    required this.deliveredOrders,
    required this.cancelledOrders,
    required this.totalRevenue,
    required this.totalRefunded,
    required this.pendingDeliveries,
    required this.completedDeliveries,
    required this.lowStockProducts,
  });

  factory DashboardMetricsModel.fromJson(Map<String, dynamic> json) {
    // Deliveries: pending = assignedDeliveries + outForDeliveryDeliveries
    final assigned = (json['assignedDeliveries'] as num?)?.toInt() ?? 0;
    final outForDel = (json['outForDeliveryDeliveries'] as num?)?.toInt() ?? 0;
    final fallbackPendingDel = assigned + outForDel;

    // Revenue: netRevenue or grossRevenue or totalRevenue
    final revenue = (json['netRevenue'] ?? json['grossRevenue'] ?? json['totalRevenue'] as num?)?.toDouble() ?? 0.0;

    return DashboardMetricsModel(
      totalCustomers: (json['totalCustomers'] as num?)?.toInt() ?? 0,
      activeCustomers: (json['activeCustomers'] as num?)?.toInt() ?? 0,
      totalProducts: (json['totalProducts'] as num?)?.toInt() ?? 0,
      activeCategories: (json['activeCategories'] as num?)?.toInt() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      pendingOrders: (json['pendingOrders'] as num?)?.toInt() ?? 0,
      confirmedOrders: (json['confirmedOrders'] as num?)?.toInt() ?? 0,
      deliveredOrders: (json['deliveredOrders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      totalRevenue: revenue,
      totalRefunded: (json['totalRefunded'] as num?)?.toDouble() ?? 0.0,
      pendingDeliveries: (json['pendingDeliveries'] as num?)?.toInt() ?? fallbackPendingDel,
      completedDeliveries: (json['completedDeliveries'] ?? json['deliveredDeliveries'] as num?)?.toInt() ?? 0,
      lowStockProducts: (json['lowStockProducts'] as num?)?.toInt() ?? 0,
    );
  }
}

class SalesDataPoint {
  final String label;
  final double amount;
  final int orderCount;

  const SalesDataPoint({
    required this.label,
    required this.amount,
    required this.orderCount,
  });

  factory SalesDataPoint.fromJson(Map<String, dynamic> json) {
    return SalesDataPoint(
      label: json['dateLabel'] as String? ?? (json['label'] as String? ?? ''),
      amount: (json['revenue'] ?? json['amount'] as num?)?.toDouble() ?? 0.0,
      orderCount: (json['orderCount'] as num?)?.toInt() ?? 0,
    );
  }
}
