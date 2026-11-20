class AuditLogModel {
  final int id;
  final int? adminUserId;
  final String action;
  final String module;
  final String? entityType;
  final String? entityId;
  final String? oldValue;
  final String? newValue;
  final String? ipAddress;
  final String? correlationId;
  final DateTime createdAt;

  const AuditLogModel({
    required this.id,
    this.adminUserId,
    required this.action,
    required this.module,
    this.entityType,
    this.entityId,
    this.oldValue,
    this.newValue,
    this.ipAddress,
    this.correlationId,
    required this.createdAt,
  });

  factory AuditLogModel.fromJson(Map<String, dynamic> json) {
    return AuditLogModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      adminUserId: (json['adminUserId'] as num?)?.toInt(),
      action: json['action'] as String? ?? '',
      module: json['module'] as String? ?? '',
      entityType: json['entityType'] as String?,
      entityId: json['entityId']?.toString(),
      oldValue: json['oldValue'] as String?,
      newValue: json['newValue'] as String?,
      ipAddress: json['ipAddress'] as String?,
      correlationId: json['correlationId'] as String?,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
