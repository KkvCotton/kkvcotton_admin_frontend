class OrderItemModel {
  final int id;
  final int productId;
  final int? variantId;
  final String productName;
  final String sku;
  final double unitPrice;
  final int quantity;
  final double totalPrice;
  final String? attributes;
  final String? imageUrl;

  const OrderItemModel({
    required this.id,
    required this.productId,
    this.variantId,
    required this.productName,
    required this.sku,
    required this.unitPrice,
    required this.quantity,
    required this.totalPrice,
    this.attributes,
    this.imageUrl,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> json) {
    return OrderItemModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      productId: (json['productId'] as num?)?.toInt() ?? 0,
      variantId: (json['variantId'] as num?)?.toInt(),
      productName: json['productNameSnapshot'] as String? ?? (json['productName'] as String? ?? ''),
      sku: json['skuSnapshot'] as String? ?? (json['sku'] as String? ?? ''),
      unitPrice: (json['unitPriceSnapshot'] as num?)?.toDouble() ?? (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      totalPrice: (json['totalPrice'] as num?)?.toDouble() ?? 0.0,
      attributes: json['attributesSnapshot'] as String? ?? json['attributes'] as String?,
      imageUrl: json['imageUrl'] as String? ?? json['productImageUrl'] as String?,
    );
  }
}

class OrderStatusHistoryModel {
  final int id;
  final String? previousStatus;
  final String newStatus;
  final String? comment;
  final String? updatedBy;
  final DateTime createdAt;

  const OrderStatusHistoryModel({
    required this.id,
    this.previousStatus,
    required this.newStatus,
    this.comment,
    this.updatedBy,
    required this.createdAt,
  });

  factory OrderStatusHistoryModel.fromJson(Map<String, dynamic> json) {
    return OrderStatusHistoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      previousStatus: json['previousStatus'] as String?,
      newStatus: json['newStatus'] as String? ?? '',
      comment: json['comment'] as String?,
      updatedBy: json['updatedBy'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class OrderModel {
  final int id;
  final String orderNumber;
  final int customerId;
  final String? customerName;
  final String? customerEmail;
  final String? customerPhone;
  final DateTime orderDate;
  final String orderStatus;
  final String paymentStatus;
  final String paymentMethod;
  final double subtotal;
  final double discountAmount;
  final double taxAmount;
  final double shippingCharge;
  final double totalAmount;
  final String? cancellationReason;
  final String? notes;
  final String? shippingAddressSnapshot;
  final String? billingAddressSnapshot;
  final List<OrderItemModel> items;
  final List<OrderStatusHistoryModel> statusHistory;
  final String? deliveryStatus;
  final String? deliveryPersonName;
  final String? trackingNumber;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.customerId,
    this.customerName,
    this.customerEmail,
    this.customerPhone,
    required this.orderDate,
    required this.orderStatus,
    required this.paymentStatus,
    required this.paymentMethod,
    required this.subtotal,
    required this.discountAmount,
    required this.taxAmount,
    required this.shippingCharge,
    required this.totalAmount,
    this.cancellationReason,
    this.notes,
    this.shippingAddressSnapshot,
    this.billingAddressSnapshot,
    this.items = const [],
    this.statusHistory = const [],
    this.deliveryStatus,
    this.deliveryPersonName,
    this.trackingNumber,
  });

  factory OrderModel.fromJson(Map<String, dynamic> json) {
    return OrderModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      orderNumber: json['orderNumber'] as String? ?? '',
      customerId: (json['customerId'] as num?)?.toInt() ?? 0,
      customerName: json['customerName'] as String?,
      customerEmail: json['customerEmail'] as String?,
      customerPhone: json['customerPhone'] as String?,
      orderDate: json['orderDate'] != null
          ? DateTime.tryParse(json['orderDate'].toString()) ?? DateTime.now()
          : DateTime.now(),
      orderStatus: json['orderStatus'] as String? ?? 'PENDING',
      paymentStatus: json['paymentStatus'] as String? ?? 'PENDING',
      paymentMethod: json['paymentMethod'] as String? ?? 'RAZORPAY',
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0.0,
      discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0.0,
      taxAmount: (json['taxAmount'] as num?)?.toDouble() ?? 0.0,
      shippingCharge: (json['shippingCharge'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      cancellationReason: json['cancellationReason'] as String?,
      notes: json['notes'] as String?,
      shippingAddressSnapshot: json['shippingAddressSnapshot'] as String?,
      billingAddressSnapshot: json['billingAddressSnapshot'] as String?,
      items: (json['items'] as List<dynamic>?)
              ?.map((e) => OrderItemModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      statusHistory: (json['statusHistory'] as List<dynamic>?)
              ?.map((e) => OrderStatusHistoryModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      deliveryStatus: json['deliveryStatus'] as String?,
      deliveryPersonName: json['deliveryPersonName'] as String?,
      trackingNumber: json['trackingNumber'] as String?,
    );
  }
}
