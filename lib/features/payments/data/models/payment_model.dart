class PaymentTransactionModel {
  final int id;
  final int paymentId;
  final String transactionType;
  final String status;
  final String? rawRequest;
  final String? rawResponse;
  final DateTime createdAt;

  const PaymentTransactionModel({
    required this.id,
    required this.paymentId,
    required this.transactionType,
    required this.status,
    this.rawRequest,
    this.rawResponse,
    required this.createdAt,
  });

  factory PaymentTransactionModel.fromJson(Map<String, dynamic> json) {
    return PaymentTransactionModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      paymentId: (json['paymentId'] as num?)?.toInt() ?? 0,
      transactionType: json['transactionType'] as String? ?? 'VERIFICATION',
      status: json['status'] as String? ?? 'SUCCESS',
      rawRequest: json['rawRequest'] as String?,
      rawResponse: json['rawResponse'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class RefundModel {
  final int id;
  final int paymentId;
  final int orderId;
  final String? razorpayRefundId;
  final double amount;
  final String currency;
  final String status; // 'PENDING', 'PROCESSED', 'FAILED'
  final String? reason;
  final String? authorizedBy;
  final DateTime createdAt;

  const RefundModel({
    required this.id,
    required this.paymentId,
    required this.orderId,
    this.razorpayRefundId,
    required this.amount,
    required this.currency,
    required this.status,
    this.reason,
    this.authorizedBy,
    required this.createdAt,
  });

  factory RefundModel.fromJson(Map<String, dynamic> json) {
    return RefundModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      paymentId: (json['paymentId'] as num?)?.toInt() ?? 0,
      orderId: (json['orderId'] as num?)?.toInt() ?? 0,
      razorpayRefundId: json['razorpayRefundId'] as String?,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'INR',
      status: json['status'] as String? ?? 'PENDING',
      reason: json['reason'] as String?,
      authorizedBy: json['authorizedBy'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class PaymentModel {
  final int id;
  final int orderId;
  final String? orderNumber;
  final String? customerName;
  final String razorpayOrderId;
  final String? razorpayPaymentId;
  final double amount;
  final String currency;
  final String status;
  final String? paymentMethodDetail;
  final String? errorCode;
  final String? errorDescription;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final List<RefundModel> refunds;
  final List<PaymentTransactionModel> transactions;

  const PaymentModel({
    required this.id,
    required this.orderId,
    this.orderNumber,
    this.customerName,
    required this.razorpayOrderId,
    this.razorpayPaymentId,
    required this.amount,
    required this.currency,
    required this.status,
    this.paymentMethodDetail,
    this.errorCode,
    this.errorDescription,
    required this.createdAt,
    this.updatedAt,
    this.refunds = const [],
    this.transactions = const [],
  });

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      orderId: (json['orderId'] as num?)?.toInt() ?? 0,
      orderNumber: json['orderNumber'] as String?,
      customerName: json['customerName'] as String?,
      razorpayOrderId: json['razorpayOrderId'] as String? ?? '',
      razorpayPaymentId: json['razorpayPaymentId'] as String?,
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      currency: json['currency'] as String? ?? 'INR',
      status: json['status'] as String? ?? 'CREATED',
      paymentMethodDetail: json['paymentMethodDetail'] as String?,
      errorCode: json['errorCode'] as String?,
      errorDescription: json['errorDescription'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null ? DateTime.tryParse(json['updatedAt'].toString()) : null,
      refunds: (json['refunds'] as List<dynamic>?)
              ?.map((e) => RefundModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      transactions: (json['transactions'] as List<dynamic>?)
              ?.map((e) => PaymentTransactionModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
