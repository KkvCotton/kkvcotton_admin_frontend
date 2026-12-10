class DashboardMetricsModel {
  final String filter;
  final int totalCustomers;
  final int activeCustomers;
  final int totalProducts;
  final int activeProducts;
  final int activeCategories;
  final int lowStockProducts;
  final int totalOrders;
  final int pendingOrders;
  final int confirmedOrders;
  final int processingOrders;
  final int packedOrders;
  final int shippedOrders;
  final int outForDeliveryOrders;
  final int deliveredOrders;
  final int cancelledOrders;
  final double grossRevenue;
  final double totalRevenue;
  final double totalRefunded;
  final double previousNetRevenue;
  final double? revenueChangePercent;
  final double capturedPaymentsAmount;
  final double pendingPaymentsAmount;
  final int successfulPaymentsCount;
  final int pendingPaymentsCount;
  final int failedPaymentsCount;
  final int refundsCount;
  final int pendingDeliveries;
  final int completedDeliveries;
  final int failedDeliveries;
  final double? onTimeDeliveryRate;
  final List<TopSellingProductItem> topSellingProducts;
  final List<LowStockProductItem> lowStockProductItems;
  final List<RecentOrderItem> recentOrders;

  const DashboardMetricsModel({
    this.filter = 'LAST_30_DAYS',
    required this.totalCustomers,
    required this.activeCustomers,
    required this.totalProducts,
    this.activeProducts = 0,
    required this.activeCategories,
    required this.lowStockProducts,
    required this.totalOrders,
    required this.pendingOrders,
    required this.confirmedOrders,
    this.processingOrders = 0,
    this.packedOrders = 0,
    this.shippedOrders = 0,
    this.outForDeliveryOrders = 0,
    required this.deliveredOrders,
    required this.cancelledOrders,
    this.grossRevenue = 0.0,
    required this.totalRevenue,
    required this.totalRefunded,
    this.previousNetRevenue = 0.0,
    this.revenueChangePercent,
    this.capturedPaymentsAmount = 0.0,
    this.pendingPaymentsAmount = 0.0,
    this.successfulPaymentsCount = 0,
    this.pendingPaymentsCount = 0,
    this.failedPaymentsCount = 0,
    this.refundsCount = 0,
    required this.pendingDeliveries,
    required this.completedDeliveries,
    this.failedDeliveries = 0,
    this.onTimeDeliveryRate,
    this.topSellingProducts = const [],
    this.lowStockProductItems = const [],
    this.recentOrders = const [],
  });

  int get inProgressOrders =>
      confirmedOrders +
      processingOrders +
      packedOrders +
      shippedOrders +
      outForDeliveryOrders;

  factory DashboardMetricsModel.fromJson(Map<String, dynamic> json) {
    final assigned = (json['assignedDeliveries'] as num?)?.toInt() ?? 0;
    final outForDel = (json['outForDeliveryDeliveries'] as num?)?.toInt() ?? 0;
    final fallbackPendingDel = assigned + outForDel;

    final revenue =
        (json['netRevenue'] ?? json['grossRevenue'] ?? json['totalRevenue'] as num?)
            ?.toDouble() ??
        0.0;

    final rawTopSelling = json['topSellingProducts'] as List<dynamic>? ?? [];
    final rawLowStock = json['lowStockProductItems'] as List<dynamic>? ?? [];
    final rawRecentOrders = json['recentOrders'] as List<dynamic>? ?? [];

    return DashboardMetricsModel(
      filter: json['filter']?.toString() ?? 'LAST_30_DAYS',
      totalCustomers: (json['totalCustomers'] as num?)?.toInt() ?? 0,
      activeCustomers: (json['activeCustomers'] as num?)?.toInt() ?? 0,
      totalProducts: (json['totalProducts'] as num?)?.toInt() ?? 0,
      activeProducts: (json['activeProducts'] as num?)?.toInt() ?? 0,
      activeCategories: (json['activeCategories'] as num?)?.toInt() ?? 0,
      lowStockProducts: (json['lowStockProducts'] as num?)?.toInt() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      pendingOrders: (json['pendingOrders'] as num?)?.toInt() ?? 0,
      confirmedOrders: (json['confirmedOrders'] as num?)?.toInt() ?? 0,
      processingOrders: (json['processingOrders'] as num?)?.toInt() ?? 0,
      packedOrders: (json['packedOrders'] as num?)?.toInt() ?? 0,
      shippedOrders: (json['shippedOrders'] as num?)?.toInt() ?? 0,
      outForDeliveryOrders: (json['outForDeliveryOrders'] as num?)?.toInt() ?? 0,
      deliveredOrders: (json['deliveredOrders'] as num?)?.toInt() ?? 0,
      cancelledOrders: (json['cancelledOrders'] as num?)?.toInt() ?? 0,
      grossRevenue: (json['grossRevenue'] as num?)?.toDouble() ?? revenue,
      totalRevenue: revenue,
      totalRefunded: (json['totalRefunded'] as num?)?.toDouble() ?? 0.0,
      previousNetRevenue:
          (json['previousNetRevenue'] as num?)?.toDouble() ?? 0.0,
      revenueChangePercent:
          (json['revenueChangePercent'] as num?)?.toDouble(),
      capturedPaymentsAmount:
          (json['capturedPaymentsAmount'] as num?)?.toDouble() ?? 0.0,
      pendingPaymentsAmount:
          (json['pendingPaymentsAmount'] as num?)?.toDouble() ?? 0.0,
      successfulPaymentsCount:
          (json['successfulPaymentsCount'] as num?)?.toInt() ?? 0,
      pendingPaymentsCount:
          (json['pendingPaymentsCount'] as num?)?.toInt() ?? 0,
      failedPaymentsCount:
          (json['failedPaymentsCount'] as num?)?.toInt() ?? 0,
      refundsCount: (json['refundsCount'] as num?)?.toInt() ?? 0,
      pendingDeliveries:
          (json['pendingDeliveries'] as num?)?.toInt() ?? fallbackPendingDel,
      completedDeliveries:
          (json['completedDeliveries'] ?? json['deliveredDeliveries'] as num?)
              ?.toInt() ??
          0,
      failedDeliveries: (json['failedDeliveries'] as num?)?.toInt() ?? 0,
      onTimeDeliveryRate: (json['onTimeDeliveryRate'] as num?)?.toDouble(),
      topSellingProducts: rawTopSelling
          .whereType<Map<String, dynamic>>()
          .map(TopSellingProductItem.fromJson)
          .toList(),
      lowStockProductItems: rawLowStock
          .whereType<Map<String, dynamic>>()
          .map(LowStockProductItem.fromJson)
          .toList(),
      recentOrders: rawRecentOrders
          .whereType<Map<String, dynamic>>()
          .map(RecentOrderItem.fromJson)
          .toList(),
    );
  }
}

class TopSellingProductItem {
  final int productId;
  final String productName;
  final String sku;
  final int unitsSold;
  final double totalRevenue;

  const TopSellingProductItem({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.unitsSold,
    required this.totalRevenue,
  });

  factory TopSellingProductItem.fromJson(Map<String, dynamic> json) {
    return TopSellingProductItem(
      productId: (json['productId'] as num?)?.toInt() ?? 0,
      productName: json['productName']?.toString() ?? '',
      sku: json['sku']?.toString() ?? '',
      unitsSold: (json['unitsSold'] as num?)?.toInt() ?? 0,
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class LowStockProductItem {
  final int productId;
  final String productName;
  final String sku;
  final int stockQuantity;
  final int lowStockThreshold;
  final double price;

  const LowStockProductItem({
    required this.productId,
    required this.productName,
    required this.sku,
    required this.stockQuantity,
    required this.lowStockThreshold,
    required this.price,
  });

  factory LowStockProductItem.fromJson(Map<String, dynamic> json) {
    return LowStockProductItem(
      productId: (json['productId'] as num?)?.toInt() ?? 0,
      productName: json['productName']?.toString() ?? '',
      sku: json['sku']?.toString() ?? '',
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      lowStockThreshold: (json['lowStockThreshold'] as num?)?.toInt() ?? 5,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class RecentOrderItem {
  final int orderId;
  final String orderNumber;
  final String customerName;
  final String customerEmail;
  final double totalAmount;
  final String orderStatus;
  final String paymentStatus;
  final DateTime? orderDate;

  const RecentOrderItem({
    required this.orderId,
    required this.orderNumber,
    required this.customerName,
    required this.customerEmail,
    required this.totalAmount,
    required this.orderStatus,
    required this.paymentStatus,
    this.orderDate,
  });

  factory RecentOrderItem.fromJson(Map<String, dynamic> json) {
    return RecentOrderItem(
      orderId: (json['orderId'] as num?)?.toInt() ?? 0,
      orderNumber: json['orderNumber']?.toString() ?? '',
      customerName: json['customerName']?.toString().trim().isNotEmpty == true
          ? json['customerName'].toString().trim()
          : 'Guest',
      customerEmail: json['customerEmail']?.toString() ?? '',
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      orderStatus: json['orderStatus']?.toString() ?? 'PENDING',
      paymentStatus: json['paymentStatus']?.toString() ?? 'PENDING',
      orderDate: json['orderDate'] != null
          ? DateTime.tryParse(json['orderDate'].toString())
          : null,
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
