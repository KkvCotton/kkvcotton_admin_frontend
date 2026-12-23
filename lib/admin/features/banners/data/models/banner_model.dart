class BannerModel {
  final int id;
  final String title;
  final String? subtitle;
  final String? description;
  final String desktopImageUrl;
  final String? mobileImageUrl;
  final String redirectType; // 'CATEGORY', 'PRODUCT', 'EXTERNAL'
  final String? redirectUrl;
  final int? categoryId;
  final String? categoryName;
  final int? productId;
  final String? productName;
  final String displayPosition; // 'HOME_HERO', 'HOME_PROMO', 'COLLECTION_HEADER'
  final int displayOrder;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool active;
  final DateTime? createdAt;

  const BannerModel({
    required this.id,
    required this.title,
    this.subtitle,
    this.description,
    required this.desktopImageUrl,
    this.mobileImageUrl,
    required this.redirectType,
    this.redirectUrl,
    this.categoryId,
    this.categoryName,
    this.productId,
    this.productName,
    required this.displayPosition,
    required this.displayOrder,
    this.startDate,
    this.endDate,
    required this.active,
    this.createdAt,
  });

  String get computedStatus {
    if (!active) return 'INACTIVE';
    final now = DateTime.now();
    if (startDate != null && startDate!.isAfter(now)) return 'SCHEDULED';
    if (endDate != null && endDate!.isBefore(now)) return 'EXPIRED';
    return 'ACTIVE';
  }

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    return BannerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String?,
      description: json['description'] as String?,
      desktopImageUrl: json['desktopImageUrl'] as String? ?? '',
      mobileImageUrl: json['mobileImageUrl'] as String?,
      redirectType: json['redirectType'] as String? ?? 'CATEGORY',
      redirectUrl: json['redirectUrl'] as String?,
      categoryId: (json['categoryId'] as num?)?.toInt(),
      categoryName: json['categoryName'] as String?,
      productId: (json['productId'] as num?)?.toInt(),
      productName: json['productName'] as String?,
      displayPosition: json['displayPosition'] as String? ?? 'HOME_HERO',
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      startDate: json['startDate'] != null
          ? DateTime.tryParse(json['startDate'].toString())
          : null,
      endDate: json['endDate'] != null
          ? DateTime.tryParse(json['endDate'].toString())
          : null,
      active: json['active'] as bool? ?? (json['isActive'] as bool? ?? true),
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'subtitle': subtitle,
      'description': description,
      'desktopImageUrl': desktopImageUrl,
      'mobileImageUrl': mobileImageUrl,
      'redirectType': redirectType,
      'redirectUrl': redirectUrl,
      'categoryId': categoryId,
      'productId': productId,
      'displayPosition': displayPosition,
      'displayOrder': displayOrder,
      'startDate': startDate?.toIso8601String(),
      'endDate': endDate?.toIso8601String(),
      'isActive': active,
    };
  }
}
