class NotificationOverviewModel {
  final int unreadAdminAlerts;
  final int totalAdminAlerts;
  final int sentToday;
  final double deliveryRatePercent;
  final int scheduledBroadcasts;
  final DateTime? nextScheduledAt;
  final int failedDeliveries;
  final int activeCustomerCount;

  const NotificationOverviewModel({
    required this.unreadAdminAlerts,
    required this.totalAdminAlerts,
    required this.sentToday,
    required this.deliveryRatePercent,
    required this.scheduledBroadcasts,
    this.nextScheduledAt,
    required this.failedDeliveries,
    this.activeCustomerCount = 0,
  });

  factory NotificationOverviewModel.fromJson(Map<String, dynamic> json) {
    return NotificationOverviewModel(
      unreadAdminAlerts: (json['unreadAdminAlerts'] as num?)?.toInt() ?? 0,
      totalAdminAlerts: (json['totalAdminAlerts'] as num?)?.toInt() ?? 0,
      sentToday: (json['sentToday'] as num?)?.toInt() ?? 0,
      deliveryRatePercent:
          (json['deliveryRatePercent'] as num?)?.toDouble() ?? 100.0,
      scheduledBroadcasts:
          (json['scheduledBroadcasts'] as num?)?.toInt() ?? 0,
      nextScheduledAt: json['nextScheduledAt'] != null
          ? DateTime.tryParse(json['nextScheduledAt'].toString())
          : null,
      failedDeliveries: (json['failedDeliveries'] as num?)?.toInt() ?? 0,
      activeCustomerCount:
          (json['activeCustomerCount'] as num?)?.toInt() ?? 0,
    );
  }
}

class AdminAlertModel {
  final String alertKey;
  final String title;
  final String message;
  final String category;
  final String categoryLabel;
  final bool read;
  final DateTime createdAt;
  final String actionLabel;
  final String targetRoute;
  final String? referenceCode;

  const AdminAlertModel({
    required this.alertKey,
    required this.title,
    required this.message,
    required this.category,
    required this.categoryLabel,
    required this.read,
    required this.createdAt,
    required this.actionLabel,
    required this.targetRoute,
    this.referenceCode,
  });

  factory AdminAlertModel.fromJson(Map<String, dynamic> json) {
    return AdminAlertModel(
      alertKey: json['alertKey']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'ORDERS',
      categoryLabel: json['categoryLabel']?.toString() ?? 'Orders',
      read: json['read'] == true,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      actionLabel: json['actionLabel']?.toString() ?? 'View',
      targetRoute: json['targetRoute']?.toString() ?? '/admin/dashboard',
      referenceCode: json['referenceCode']?.toString(),
    );
  }
}

class NotificationBroadcastModel {
  final int id;
  final String title;
  final String message;
  final String category;
  final String audience;
  final String channel;
  final String status;
  final String? targetRoute;
  final String? imageUrl;
  final DateTime? scheduledAt;
  final DateTime? sentAt;
  final int recipientCount;
  final int deliveredCount;
  final int openedCount;
  final String? createdBy;
  final DateTime createdAt;

  const NotificationBroadcastModel({
    required this.id,
    required this.title,
    required this.message,
    required this.category,
    required this.audience,
    required this.channel,
    required this.status,
    this.targetRoute,
    this.imageUrl,
    this.scheduledAt,
    this.sentAt,
    required this.recipientCount,
    required this.deliveredCount,
    this.openedCount = 0,
    this.createdBy,
    required this.createdAt,
  });

  factory NotificationBroadcastModel.fromJson(Map<String, dynamic> json) {
    return NotificationBroadcastModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      category: json['category']?.toString() ?? 'GENERAL',
      audience: json['audience']?.toString() ?? 'ALL_CUSTOMERS',
      channel: json['channel']?.toString() ?? 'IN_APP',
      status: json['status']?.toString() ?? 'DRAFT',
      targetRoute: json['targetRoute']?.toString(),
      imageUrl: json['imageUrl']?.toString(),
      scheduledAt: json['scheduledAt'] != null
          ? DateTime.tryParse(json['scheduledAt'].toString())
          : null,
      sentAt: json['sentAt'] != null
          ? DateTime.tryParse(json['sentAt'].toString())
          : null,
      recipientCount: (json['recipientCount'] as num?)?.toInt() ?? 0,
      deliveredCount: (json['deliveredCount'] as num?)?.toInt() ?? 0,
      openedCount: (json['openedCount'] as num?)?.toInt() ?? 0,
      createdBy: json['createdBy']?.toString(),
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

class NotificationTriggerModel {
  final int id;
  final String triggerKey;
  final String name;
  final String description;
  final String category;
  final String eventGroup;
  final String channel;
  final String targetAudience;
  final bool emailEnabled;
  final bool smsEnabled;
  final bool pushEnabled;
  final String templateSubject;
  final String templateBody;
  final String? eventType;
  final String? conditionRule;
  final String smsTemplateBody;
  final String pushTemplateTitle;
  final String pushTemplateBody;
  final String fallbackCustomerName;
  final String fallbackTrackingUrl;
  final bool active;
  final int totalDispatched;
  final DateTime? lastTriggeredAt;

  const NotificationTriggerModel({
    required this.id,
    required this.triggerKey,
    required this.name,
    required this.description,
    required this.category,
    this.eventGroup = 'ORDERS_DELIVERY',
    required this.channel,
    required this.targetAudience,
    this.emailEnabled = true,
    this.smsEnabled = false,
    this.pushEnabled = true,
    this.templateSubject = '',
    this.templateBody = '',
    this.eventType,
    this.conditionRule,
    this.smsTemplateBody = '',
    this.pushTemplateTitle = '',
    this.pushTemplateBody = '',
    this.fallbackCustomerName = 'Valued Customer',
    this.fallbackTrackingUrl = 'kkvcotton.in/orders',
    required this.active,
    required this.totalDispatched,
    this.lastTriggeredAt,
  });

  factory NotificationTriggerModel.fromJson(Map<String, dynamic> json) {
    final rawChannel = json['channel']?.toString() ?? 'IN_APP';
    final upperChannel = rawChannel.toUpperCase();
    return NotificationTriggerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      triggerKey: json['triggerKey']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      category: json['category']?.toString() ?? 'ORDERS',
      eventGroup: json['eventGroup']?.toString() ?? 'ORDERS_DELIVERY',
      channel: rawChannel,
      targetAudience: json['targetAudience']?.toString() ?? 'ADMIN',
      emailEnabled: json['emailEnabled'] as bool? ??
          upperChannel.contains('EMAIL'),
      smsEnabled: json['smsEnabled'] as bool? ?? upperChannel.contains('SMS'),
      pushEnabled: json['pushEnabled'] as bool? ??
          (upperChannel.contains('IN_APP') || upperChannel.contains('PUSH')),
      templateSubject:
          json['templateSubject']?.toString() ?? json['name']?.toString() ?? '',
      templateBody: json['templateBody']?.toString() ??
          json['description']?.toString() ??
          '',
      eventType: json['eventType']?.toString(),
      conditionRule: json['conditionRule']?.toString(),
      smsTemplateBody: json['smsTemplateBody']?.toString() ??
          json['templateBody']?.toString() ??
          json['description']?.toString() ??
          '',
      pushTemplateTitle: json['pushTemplateTitle']?.toString() ??
          json['templateSubject']?.toString() ??
          json['name']?.toString() ??
          '',
      pushTemplateBody: json['pushTemplateBody']?.toString() ??
          json['templateBody']?.toString() ??
          json['description']?.toString() ??
          '',
      fallbackCustomerName:
          json['fallbackCustomerName']?.toString() ?? 'Valued Customer',
      fallbackTrackingUrl:
          json['fallbackTrackingUrl']?.toString() ?? 'kkvcotton.in/orders',
      active: json['active'] == true,
      totalDispatched: (json['totalDispatched'] as num?)?.toInt() ?? 0,
      lastTriggeredAt: json['lastTriggeredAt'] != null
          ? DateTime.tryParse(json['lastTriggeredAt'].toString())
          : null,
    );
  }

  NotificationTriggerModel copyWith({
    String? name,
    String? description,
    bool? emailEnabled,
    bool? smsEnabled,
    bool? pushEnabled,
    String? templateSubject,
    String? templateBody,
    String? smsTemplateBody,
    String? pushTemplateTitle,
    String? pushTemplateBody,
    bool? active,
  }) {
    final nextEmail = emailEnabled ?? this.emailEnabled;
    final nextSms = smsEnabled ?? this.smsEnabled;
    final nextPush = pushEnabled ?? this.pushEnabled;
    final tokens = <String>[
      if (nextEmail) 'EMAIL',
      if (nextSms) 'SMS',
      if (nextPush) 'IN_APP',
    ];
    return NotificationTriggerModel(
      id: id,
      triggerKey: triggerKey,
      name: name ?? this.name,
      description: description ?? this.description,
      category: category,
      eventGroup: eventGroup,
      channel: tokens.isEmpty ? 'IN_APP' : tokens.join(','),
      targetAudience: targetAudience,
      emailEnabled: nextEmail,
      smsEnabled: nextSms,
      pushEnabled: nextPush,
      templateSubject: templateSubject ?? this.templateSubject,
      templateBody: templateBody ?? this.templateBody,
      eventType: eventType,
      conditionRule: conditionRule,
      smsTemplateBody: smsTemplateBody ?? this.smsTemplateBody,
      pushTemplateTitle: pushTemplateTitle ?? this.pushTemplateTitle,
      pushTemplateBody: pushTemplateBody ?? this.pushTemplateBody,
      fallbackCustomerName: fallbackCustomerName,
      fallbackTrackingUrl: fallbackTrackingUrl,
      active: active ?? this.active,
      totalDispatched: totalDispatched,
      lastTriggeredAt: lastTriggeredAt,
    );
  }

  Map<String, dynamic> toBatchUpdateJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'channel': channel,
      'emailEnabled': emailEnabled,
      'smsEnabled': smsEnabled,
      'pushEnabled': pushEnabled,
      'templateSubject': templateSubject,
      'templateBody': templateBody,
      'smsTemplateBody': smsTemplateBody,
      'pushTemplateTitle': pushTemplateTitle,
      'pushTemplateBody': pushTemplateBody,
      'active': active,
    };
  }
}

class ChannelDeliveryMetricModel {
  final String channel;
  final String label;
  final int deliveredCount;
  final int failedCount;
  final double deliveryRatePercent;

  const ChannelDeliveryMetricModel({
    required this.channel,
    required this.label,
    required this.deliveredCount,
    required this.failedCount,
    required this.deliveryRatePercent,
  });

  factory ChannelDeliveryMetricModel.fromJson(Map<String, dynamic> json) {
    return ChannelDeliveryMetricModel(
      channel: json['channel']?.toString() ?? 'IN_APP',
      label: json['label']?.toString() ?? 'In-App Push',
      deliveredCount: (json['deliveredCount'] as num?)?.toInt() ?? 0,
      failedCount: (json['failedCount'] as num?)?.toInt() ?? 0,
      deliveryRatePercent:
          (json['deliveryRatePercent'] as num?)?.toDouble() ?? 0.0,
    );
  }
}

class NotificationDeliveryLogModel {
  final int id;
  final int? customerId;
  final String recipientName;
  final String recipientContact;
  final String channel;
  final String status;
  final String? statusReason;
  final DateTime? openedAt;
  final DateTime attemptedAt;

  const NotificationDeliveryLogModel({
    required this.id,
    this.customerId,
    required this.recipientName,
    required this.recipientContact,
    required this.channel,
    required this.status,
    this.statusReason,
    this.openedAt,
    required this.attemptedAt,
  });

  factory NotificationDeliveryLogModel.fromJson(Map<String, dynamic> json) {
    return NotificationDeliveryLogModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      customerId: (json['customerId'] as num?)?.toInt(),
      recipientName: json['recipientName']?.toString() ?? 'Customer',
      recipientContact: json['recipientContact']?.toString() ?? '',
      channel: json['channel']?.toString() ?? 'IN_APP',
      status: json['status']?.toString() ?? 'DELIVERED',
      statusReason: json['statusReason']?.toString(),
      openedAt: json['openedAt'] != null
          ? DateTime.tryParse(json['openedAt'].toString())
          : null,
      attemptedAt: json['attemptedAt'] != null
          ? (DateTime.tryParse(json['attemptedAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
    );
  }
}

class BroadcastDeliverySummaryModel {
  final int id;
  final String title;
  final String audience;
  final String status;
  final DateTime? sentAt;
  final DateTime createdAt;
  final int totalRecipients;
  final int deliveredCount;
  final int openedCount;
  final int failedCount;
  final double deliveryRatePercent;
  final double openRatePercent;
  final List<ChannelDeliveryMetricModel> channels;
  final List<NotificationDeliveryLogModel> logs;

  const BroadcastDeliverySummaryModel({
    required this.id,
    required this.title,
    required this.audience,
    required this.status,
    this.sentAt,
    required this.createdAt,
    required this.totalRecipients,
    required this.deliveredCount,
    required this.openedCount,
    required this.failedCount,
    required this.deliveryRatePercent,
    required this.openRatePercent,
    required this.channels,
    required this.logs,
  });

  factory BroadcastDeliverySummaryModel.fromJson(Map<String, dynamic> json) {
    final channelsRaw = json['channels'] as List<dynamic>? ?? const [];
    final logsRaw = json['logs'] as List<dynamic>? ?? const [];
    return BroadcastDeliverySummaryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? '',
      audience: json['audience']?.toString() ?? 'ALL_CUSTOMERS',
      status: json['status']?.toString() ?? 'SENT',
      sentAt: json['sentAt'] != null
          ? DateTime.tryParse(json['sentAt'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? (DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now())
          : DateTime.now(),
      totalRecipients: (json['totalRecipients'] as num?)?.toInt() ?? 0,
      deliveredCount: (json['deliveredCount'] as num?)?.toInt() ?? 0,
      openedCount: (json['openedCount'] as num?)?.toInt() ?? 0,
      failedCount: (json['failedCount'] as num?)?.toInt() ?? 0,
      deliveryRatePercent:
          (json['deliveryRatePercent'] as num?)?.toDouble() ?? 0.0,
      openRatePercent: (json['openRatePercent'] as num?)?.toDouble() ?? 0.0,
      channels: channelsRaw
          .map(
            (e) =>
                ChannelDeliveryMetricModel.fromJson(e as Map<String, dynamic>),
          )
          .toList(),
      logs: logsRaw
          .map(
            (e) => NotificationDeliveryLogModel.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList(),
    );
  }
}
