class CategoryModel {
  final int id;
  final String name;
  final String slug;
  final String? description;
  final int? parentId;
  final String? parentName;
  final String? imageUrl;
  final int displayOrder;
  final String? metaTitle;
  final String? metaDescription;
  final bool active;
  final int productCount;
  final DateTime? createdAt;

  const CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.parentId,
    this.parentName,
    this.imageUrl,
    required this.displayOrder,
    this.metaTitle,
    this.metaDescription,
    required this.active,
    this.productCount = 0,
    this.createdAt,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      description: json['description'] as String?,
      parentId: (json['parentId'] as num?)?.toInt(),
      parentName: json['parentName'] as String?,
      imageUrl: json['imageUrl'] as String?,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      metaTitle: json['metaTitle'] as String?,
      metaDescription: json['metaDescription'] as String?,
      active: json['active'] as bool? ?? (json['isActive'] as bool? ?? true),
      productCount: (json['productCount'] as num?)?.toInt() ?? 0,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'slug': slug,
      'description': description,
      'parentId': parentId,
      'imageUrl': imageUrl,
      'displayOrder': displayOrder,
      'metaTitle': metaTitle,
      'metaDescription': metaDescription,
      'isActive': active,
    };
  }
}
