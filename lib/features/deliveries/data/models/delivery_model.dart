class DeliveryPersonModel {
  final int id;
  final String fullName;
  final String phoneNumber;
  final String? vehicleNumber;
  final bool active;

  const DeliveryPersonModel({
    required this.id,
    required this.fullName,
    required this.phoneNumber,
    this.vehicleNumber,
    required this.active,
  });

  factory DeliveryPersonModel.fromJson(Map<String, dynamic> json) {
    return DeliveryPersonModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      fullName: json['fullName'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      vehicleNumber: json['vehicleNumber'] as String?,
      active: json['active'] as bool? ?? (json['isActive'] as bool? ?? true),
    );
  }
}

class DeliveryStatusHistoryModel {
  final int id;
  final String? previousStatus;
  final String newStatus;
  final String? locationNotes;
  final String? updatedBy;
  final DateTime createdAt;

  const DeliveryStatusHistoryModel({
    required this.id,
    this.previousStatus,
    required this.newStatus,
    this.locationNotes,
    this.updatedBy,
    required this.createdAt,
  });

  factory DeliveryStatusHistoryModel.fromJson(Map<String, dynamic> json) {
    return DeliveryStatusHistoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      previousStatus: json['previousStatus'] as String?,
      newStatus: json['newStatus'] as String? ?? '',
      locationNotes: json['locationNotes'] as String?,
      updatedBy: json['updatedBy'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class DeliveryModel {
  final int id;
  final int orderId;
  final String? orderNumber;
  final String? customerName;
  final String? customerPhone;
  final String? shippingAddress;
  final int? deliveryPersonId;
  final String? deliveryPersonName;
  final String? deliveryPersonPhone;
  final String trackingNumber;
  final String status;
  final DateTime? expectedDeliveryDate;
  final DateTime? pickupDate;
  final DateTime? actualDeliveryDate;
  final String? failureReason;
  final String? proofOfDeliveryUrl;
  final DateTime createdAt;
  final List<DeliveryStatusHistoryModel> timeline;

  const DeliveryModel({
    required this.id,
    required this.orderId,
    this.orderNumber,
    this.customerName,
    this.customerPhone,
    this.shippingAddress,
    this.deliveryPersonId,
    this.deliveryPersonName,
    this.deliveryPersonPhone,
    required this.trackingNumber,
    required this.status,
    this.expectedDeliveryDate,
    this.pickupDate,
    this.actualDeliveryDate,
    this.failureReason,
    this.proofOfDeliveryUrl,
    required this.createdAt,
    this.timeline = const [],
  });

  factory DeliveryModel.fromJson(Map<String, dynamic> json) {
    return DeliveryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      orderId: (json['orderId'] as num?)?.toInt() ?? 0,
      orderNumber: json['orderNumber'] as String?,
      customerName: json['customerName'] as String?,
      customerPhone: json['customerPhone'] as String?,
      shippingAddress: json['shippingAddress'] as String?,
      deliveryPersonId: (json['deliveryPersonId'] as num?)?.toInt(),
      deliveryPersonName: json['deliveryPersonName'] as String?,
      deliveryPersonPhone: json['deliveryPersonPhone'] as String?,
      trackingNumber: json['trackingNumber'] as String? ?? '',
      status: json['status'] as String? ?? 'ASSIGNED',
      expectedDeliveryDate: json['expectedDeliveryDate'] != null
          ? DateTime.tryParse(json['expectedDeliveryDate'].toString())
          : null,
      pickupDate: json['pickupDate'] != null
          ? DateTime.tryParse(json['pickupDate'].toString())
          : null,
      actualDeliveryDate: json['actualDeliveryDate'] != null
          ? DateTime.tryParse(json['actualDeliveryDate'].toString())
          : null,
      failureReason: json['failureReason'] as String?,
      proofOfDeliveryUrl: json['proofOfDeliveryUrl'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      timeline: ((json['statusHistory'] ?? json['timeline']) as List<dynamic>?)
              ?.map((e) => DeliveryStatusHistoryModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
