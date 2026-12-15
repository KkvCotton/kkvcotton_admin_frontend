library;

import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';

/// High-level customer models for KKV Cotton Storefront.

class CustomerProduct {
  final int id;
  final String name;
  final String slug;
  final String description;
  final double price;
  final double? compareAtPrice;
  final String sku;
  final int? categoryId;
  final String categoryName;
  final String? categorySlug;
  final int stockQuantity;
  final bool inStock;
  final List<String> imageUrls;
  final bool isFeatured;
  final String fabricComposition;
  final String? weaveType;
  final int? threadCount;
  final double averageRating;
  final int reviewsCount;

  const CustomerProduct({
    required this.id,
    required this.name,
    required this.slug,
    required this.description,
    required this.price,
    this.compareAtPrice,
    required this.sku,
    this.categoryId,
    this.categoryName = 'Pure Cotton',
    this.categorySlug,
    required this.stockQuantity,
    required this.inStock,
    required this.imageUrls,
    this.isFeatured = false,
    this.fabricComposition = '100% Pure Combed Cotton',
    this.weaveType = 'Traditional Handloom Weave',
    this.threadCount = 80,
    this.averageRating = 4.8,
    this.reviewsCount = 42,
  });

  String get primaryImageUrl => imageUrls.isNotEmpty ? imageUrls.first : '';

  bool get hasDiscount => compareAtPrice != null && compareAtPrice! > price;

  int get discountPercentage {
    if (!hasDiscount) return 0;
    return (((compareAtPrice! - price) / compareAtPrice!) * 100).round();
  }

  factory CustomerProduct.fromJson(dynamic raw) {
    final json = raw as Map<String, dynamic>;
    final rawImages = json['images'] ?? json['imageUrls'];
    final List<String> images = [];
    String? primaryFromList;

    void addResolvedUrl(String? rawUrl, {bool insertFirst = false}) {
      if (rawUrl == null) return;
      final trimmed = rawUrl.trim();
      if (trimmed.isEmpty) return;
      final resolved = AppConfig.resolveMediaUrl(trimmed);
      if (resolved.isEmpty) return;
      if (insertFirst) {
        images.remove(resolved);
        images.insert(0, resolved);
      } else if (!images.contains(resolved)) {
        images.add(resolved);
      }
    }

    if (rawImages is List) {
      for (final item in rawImages) {
        if (item is Map) {
          final url = item['imageUrl']?.toString() ?? item['url']?.toString();
          final isPrimary =
              item['primaryImage'] == true ||
              item['primary'] == true ||
              item['isPrimary'] == true;
          if (isPrimary && url != null && url.trim().isNotEmpty) {
            primaryFromList = url.trim();
          }
          addResolvedUrl(url);
        } else if (item != null) {
          addResolvedUrl(item.toString());
        }
      }
    } else if (rawImages is String && rawImages.isNotEmpty) {
      addResolvedUrl(rawImages);
    }

    addResolvedUrl(json['primaryImageUrl']?.toString(), insertFirst: true);
    if (primaryFromList != null) {
      addResolvedUrl(primaryFromList, insertFirst: true);
    }
    addResolvedUrl(json['imageUrl']?.toString());

    final double basePrice =
        (json['price'] as num?)?.toDouble() ??
        (json['unitPrice'] as num?)?.toDouble() ??
        0.0;
    final double? discountPrice = (json['discountPrice'] as num?)?.toDouble();
    final double effectivePrice =
        (discountPrice != null &&
            discountPrice > 0 &&
            discountPrice < basePrice)
        ? discountPrice
        : basePrice;
    final double? compareAt =
        (json['compareAtPrice'] as num?)?.toDouble() ??
        ((discountPrice != null &&
                discountPrice > 0 &&
                discountPrice < basePrice)
            ? basePrice
            : null);
    final int stock =
        (json['stockQuantity'] as num?)?.toInt() ??
        (json['stockLevel'] as num?)?.toInt() ??
        10;

    return CustomerProduct(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? 'Pure Handloom Cotton',
      slug: json['slug']?.toString() ?? 'pure-handloom-cotton',
      description:
          json['description']?.toString() ??
          json['fullDescription']?.toString() ??
          json['shortDescription']?.toString() ??
          'Finest handcrafted pure cotton woven with exceptional breathability and soft handloom texture.',
      price: effectivePrice,
      compareAtPrice: compareAt,
      sku: json['sku']?.toString() ?? 'KKV-COT-001',
      categoryId: (json['categoryId'] as num?)?.toInt(),
      categoryName:
          json['categoryName']?.toString() ??
          json['category']?['name']?.toString() ??
          'Handloom Cotton',
      categorySlug:
          json['categorySlug']?.toString() ??
          json['category']?['slug']?.toString(),
      stockQuantity: stock,
      inStock:
          stock > 0 &&
          (json['status']?.toString().toUpperCase() != 'OUT_OF_STOCK'),
      imageUrls: images,
      isFeatured:
          (json['isFeatured'] as bool?) ?? (json['featured'] as bool?) ?? false,
      fabricComposition:
          json['fabricComposition']?.toString() ??
          json['material']?.toString() ??
          '100% Pure Combed Cotton',
      weaveType:
          json['weaveType']?.toString() ??
          json['fabricInfo']?.toString() ??
          'Traditional Handloom',
      threadCount: (json['threadCount'] as num?)?.toInt() ?? 80,
      averageRating: (json['averageRating'] as num?)?.toDouble() ?? 4.8,
      reviewsCount: (json['reviewsCount'] as num?)?.toInt() ?? 36,
    );
  }
}

class CustomerCategory {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final String? imageUrl;
  final int displayOrder;
  final bool active;
  final List<CustomerCategory> children;

  const CustomerCategory({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.imageUrl,
    this.displayOrder = 0,
    this.active = true,
    this.children = const [],
  });

  factory CustomerCategory.fromJson(dynamic raw) {
    final json = raw as Map<String, dynamic>;
    final rawChildren = json['children'] as List<dynamic>? ?? [];
    final bool active =
        json['active'] as bool? ??
        (json['status'] != null
            ? json['status'].toString().toUpperCase() == 'ACTIVE'
            : true);
    final rawImage = json['imageUrl']?.toString() ?? json['image']?.toString();
    final resolvedImage = (rawImage != null && rawImage.trim().isNotEmpty)
        ? AppConfig.resolveMediaUrl(rawImage)
        : null;
    return CustomerCategory(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name']?.toString() ?? '',
      slug: json['slug']?.toString() ?? '',
      description: json['description']?.toString(),
      imageUrl: resolvedImage,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      active: active,
      children: rawChildren.map((c) => CustomerCategory.fromJson(c)).toList(),
    );
  }
}

class CustomerBanner {
  final int id;
  final String title;
  final String? subtitle;
  final String imageUrl;
  final String? mobileImageUrl;
  final String? targetUrl;
  final int displayOrder;

  const CustomerBanner({
    required this.id,
    required this.title,
    this.subtitle,
    required this.imageUrl,
    this.mobileImageUrl,
    this.targetUrl,
    this.displayOrder = 0,
  });

  factory CustomerBanner.fromJson(dynamic raw) {
    final json = raw as Map<String, dynamic>;
    final desktopRaw =
        json['desktopImageUrl']?.toString() ??
        json['imageUrl']?.toString() ??
        '';
    final mobileRaw = json['mobileImageUrl']?.toString() ?? '';
    final resolvedDesktop = desktopRaw.trim().isNotEmpty
        ? AppConfig.resolveMediaUrl(desktopRaw)
        : '';
    final resolvedMobile = mobileRaw.trim().isNotEmpty
        ? AppConfig.resolveMediaUrl(mobileRaw)
        : '';

    return CustomerBanner(
      id: (json['id'] as num?)?.toInt() ?? 0,
      title: json['title']?.toString() ?? 'Pure Cotton Heritage',
      subtitle: json['subtitle']?.toString(),
      imageUrl: resolvedDesktop.isNotEmpty ? resolvedDesktop : resolvedMobile,
      mobileImageUrl: resolvedMobile.isNotEmpty ? resolvedMobile : null,
      targetUrl:
          json['targetUrl']?.toString() ??
          json['linkUrl']?.toString() ??
          json['redirectUrl']?.toString(),
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

class CartItem {
  final int productId;
  final String name;
  final String slug;
  final double unitPrice;
  final String imageUrl;
  final int quantity;
  final int stockQuantity;
  final String fabricInfo;

  const CartItem({
    required this.productId,
    required this.name,
    required this.slug,
    required this.unitPrice,
    required this.imageUrl,
    required this.quantity,
    required this.stockQuantity,
    this.fabricInfo = '100% Cotton',
  });

  double get totalPrice => unitPrice * quantity;

  CartItem copyWith({int? quantity}) {
    return CartItem(
      productId: productId,
      name: name,
      slug: slug,
      unitPrice: unitPrice,
      imageUrl: imageUrl,
      quantity: quantity ?? this.quantity,
      stockQuantity: stockQuantity,
      fabricInfo: fabricInfo,
    );
  }

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'slug': slug,
    'unitPrice': unitPrice,
    'imageUrl': imageUrl,
    'quantity': quantity,
    'stockQuantity': stockQuantity,
    'fabricInfo': fabricInfo,
  };

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
    productId: (json['productId'] as num?)?.toInt() ?? 0,
    name: json['name']?.toString() ?? '',
    slug: json['slug']?.toString() ?? '',
    unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0.0,
    imageUrl: json['imageUrl']?.toString() ?? '',
    quantity: (json['quantity'] as num?)?.toInt() ?? 1,
    stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 10,
    fabricInfo: json['fabricInfo']?.toString() ?? '100% Cotton',
  );
}

class CustomerAddress {
  final String fullName;
  final String addressLine1;
  final String? addressLine2;
  final String city;
  final String state;
  final String postalCode;
  final String phoneNumber;
  final bool isDefault;

  const CustomerAddress({
    required this.fullName,
    required this.addressLine1,
    this.addressLine2,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.phoneNumber,
    this.isDefault = false,
  });

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'addressLine1': addressLine1,
    'addressLine2': addressLine2,
    'city': city,
    'state': state,
    'postalCode': postalCode,
    'phoneNumber': phoneNumber,
    'isDefault': isDefault,
  };

  factory CustomerAddress.fromJson(Map<String, dynamic> json) =>
      CustomerAddress(
        fullName: json['fullName']?.toString() ?? '',
        addressLine1: json['addressLine1']?.toString() ?? '',
        addressLine2: json['addressLine2']?.toString(),
        city: json['city']?.toString() ?? '',
        state: json['state']?.toString() ?? '',
        postalCode: json['postalCode']?.toString() ?? '',
        phoneNumber: json['phoneNumber']?.toString() ?? '',
        isDefault: json['isDefault'] as bool? ?? false,
      );
}
