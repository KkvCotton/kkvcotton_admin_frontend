class ProductImageModel {
  final int id;
  final String imageUrl;
  final String? altText;
  final bool primary;
  final int displayOrder;

  const ProductImageModel({
    required this.id,
    required this.imageUrl,
    this.altText,
    required this.primary,
    required this.displayOrder,
  });

  factory ProductImageModel.fromJson(Map<String, dynamic> json) {
    return ProductImageModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      imageUrl: json['imageUrl'] as String? ?? '',
      altText: json['altText'] as String?,
      primary: json['primary'] as bool? ?? (json['isPrimary'] as bool? ?? false),
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'imageUrl': imageUrl,
      'altText': altText,
      'isPrimary': primary,
      'primaryImage': primary,
      'displayOrder': displayOrder,
    };
  }
}

class ProductVariantModel {
  final int id;
  final String variantSku;
  final String? size;
  final String? color;
  final String? colorCode;
  final double additionalPrice;
  final int stockQuantity;
  final bool active;

  const ProductVariantModel({
    required this.id,
    required this.variantSku,
    this.size,
    this.color,
    this.colorCode,
    required this.additionalPrice,
    required this.stockQuantity,
    required this.active,
  });

  factory ProductVariantModel.fromJson(Map<String, dynamic> json) {
    return ProductVariantModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      variantSku: json['variantSku'] as String? ?? '',
      size: json['size'] as String?,
      color: json['color'] as String?,
      colorCode: json['colorCode'] as String?,
      additionalPrice: (json['additionalPrice'] as num?)?.toDouble() ?? 0.0,
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      active: json['active'] as bool? ?? (json['isActive'] as bool? ?? true),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'variantSku': variantSku,
      'size': size,
      'color': color,
      'colorCode': colorCode,
      'additionalPrice': additionalPrice,
      'stockQuantity': stockQuantity,
      'isActive': active,
      'active': active,
    };
  }
}

class ProductModel {
  final int id;
  final String name;
  final String slug;
  final String sku;
  final String? shortDescription;
  final String? fullDescription;
  final int categoryId;
  final String? categoryName;
  final double price;
  final double? discountPrice;
  final int stockQuantity;
  final int lowStockThreshold;
  final String status; // 'ACTIVE', 'INACTIVE', 'OUT_OF_STOCK', 'ARCHIVED'
  final bool featured;
  final bool newArrival;
  final String? material;
  final String? fabricInfo;
  final double? weightGrams;
  final String? availableSizes;
  final String? availableColours;
  final List<ProductImageModel> images;
  final List<ProductVariantModel> variants;
  final DateTime? createdAt;

  const ProductModel({
    required this.id,
    required this.name,
    required this.slug,
    required this.sku,
    this.shortDescription,
    this.fullDescription,
    required this.categoryId,
    this.categoryName,
    required this.price,
    this.discountPrice,
    required this.stockQuantity,
    required this.lowStockThreshold,
    required this.status,
    required this.featured,
    required this.newArrival,
    this.material,
    this.fabricInfo,
    this.weightGrams,
    this.availableSizes,
    this.availableColours,
    this.images = const [],
    this.variants = const [],
    this.createdAt,
  });

  String get primaryImageUrl {
    if (images.isEmpty) return '';
    final primary = images.where((img) => img.primary).firstOrNull;
    return primary?.imageUrl ?? images.first.imageUrl;
  }

  bool get isLowStock => stockQuantity <= lowStockThreshold && stockQuantity > 0;
  bool get isOutOfStock => stockQuantity <= 0;

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    return ProductModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      sku: json['sku'] as String? ?? '',
      shortDescription: json['shortDescription'] as String?,
      fullDescription: json['fullDescription'] as String?,
      categoryId: (json['categoryId'] as num?)?.toInt() ?? 0,
      categoryName: json['categoryName'] as String?,
      price: (json['price'] as num?)?.toDouble() ?? 0.0,
      discountPrice: (json['discountPrice'] as num?)?.toDouble(),
      stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
      lowStockThreshold: (json['lowStockThreshold'] as num?)?.toInt() ?? 5,
      status: json['status'] as String? ?? 'ACTIVE',
      featured: json['featured'] as bool? ?? (json['isFeatured'] as bool? ?? false),
      newArrival: json['newArrival'] as bool? ?? (json['isNewArrival'] as bool? ?? false),
      material: json['material'] as String?,
      fabricInfo: json['fabricInfo'] as String?,
      weightGrams: (json['weightGrams'] as num?)?.toDouble(),
      availableSizes: json['availableSizes'] as String?,
      availableColours: json['availableColours'] as String?,
      images: (json['images'] as List<dynamic>?)
              ?.map((e) => ProductImageModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      variants: (json['variants'] as List<dynamic>?)
              ?.map((e) => ProductVariantModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'slug': slug,
      'sku': sku,
      'shortDescription': shortDescription,
      'fullDescription': fullDescription,
      'categoryId': categoryId,
      'price': price,
      'discountPrice': discountPrice,
      'stockQuantity': stockQuantity,
      'lowStockThreshold': lowStockThreshold,
      'status': status,
      'isFeatured': featured,
      'isNewArrival': newArrival,
      'material': material,
      'fabricInfo': fabricInfo,
      'weightGrams': weightGrams,
      'availableSizes': availableSizes,
      'availableColours': availableColours,
      'images': images.map((e) => e.toJson()).toList(),
      'variants': variants.map((e) => e.toJson()).toList(),
    };
  }
}

class ProductDependenciesModel {
  final int productId;
  final int totalOrders;
  final int pendingOrders;
  final bool eligibleForPermanentDelete;

  const ProductDependenciesModel({
    required this.productId,
    required this.totalOrders,
    required this.pendingOrders,
    required this.eligibleForPermanentDelete,
  });

  factory ProductDependenciesModel.fromJson(Map<String, dynamic> json) {
    return ProductDependenciesModel(
      productId: (json['productId'] as num?)?.toInt() ?? 0,
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      pendingOrders: (json['pendingOrders'] as num?)?.toInt() ?? 0,
      eligibleForPermanentDelete:
          json['eligibleForPermanentDelete'] as bool? ?? false,
    );
  }
}
