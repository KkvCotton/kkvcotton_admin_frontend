class CustomerAddressModel {
  final int id;
  final String addressLine1;
  final String? addressLine2;
  final String? landmark;
  final String city;
  final String state;
  final String postalCode;
  final String country;
  final String addressType; // 'HOME', 'WORK'
  final bool isDefault;

  const CustomerAddressModel({
    required this.id,
    required this.addressLine1,
    this.addressLine2,
    this.landmark,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
    required this.addressType,
    required this.isDefault,
  });

  factory CustomerAddressModel.fromJson(Map<String, dynamic> json) {
    final def = json['defaultAddress'] as bool? ?? (json['isDefault'] as bool? ?? (json['default'] as bool? ?? false));
    return CustomerAddressModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      addressLine1: json['addressLine1'] as String? ?? '',
      addressLine2: json['addressLine2'] as String?,
      landmark: json['landmark'] as String?,
      city: json['city'] as String? ?? '',
      state: json['state'] as String? ?? '',
      postalCode: json['postalCode'] as String? ?? '',
      country: json['country'] as String? ?? 'India',
      addressType: json['addressType'] as String? ?? 'HOME',
      isDefault: def,
    );
  }

  String get fullAddress {
    final parts = [
      addressLine1,
      if (addressLine2 != null && addressLine2!.isNotEmpty) addressLine2!,
      if (landmark != null && landmark!.isNotEmpty) 'Near $landmark',
      '$city, $state - $postalCode',
      country,
    ];
    return parts.join(', ');
  }
}

class CustomerModel {
  final int id;
  final String firstName;
  final String? lastName;
  final String email;
  final String phoneNumber;
  final bool active;
  final int totalOrders;
  final double totalSpent;
  final DateTime? lastLoginAt;
  final DateTime? createdAt;
  final List<CustomerAddressModel> addresses;

  const CustomerModel({
    required this.id,
    required this.firstName,
    this.lastName,
    required this.email,
    required this.phoneNumber,
    required this.active,
    this.totalOrders = 0,
    this.totalSpent = 0.0,
    this.lastLoginAt,
    this.createdAt,
    this.addresses = const [],
  });

  String get fullName => lastName != null && lastName!.isNotEmpty
      ? '$firstName $lastName'
      : firstName;

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    final spend = (json['totalSpend'] ?? json['totalSpent'] as num?)?.toDouble() ?? 0.0;
    return CustomerModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String?,
      email: json['email'] as String? ?? '',
      phoneNumber: json['phoneNumber'] as String? ?? '',
      active: json['active'] as bool? ?? (json['isActive'] as bool? ?? true),
      totalOrders: (json['totalOrders'] as num?)?.toInt() ?? 0,
      totalSpent: spend,
      lastLoginAt: json['lastLoginAt'] != null ? DateTime.tryParse(json['lastLoginAt'].toString()) : null,
      createdAt: json['createdAt'] != null ? DateTime.tryParse(json['createdAt'].toString()) : null,
      addresses: (json['addresses'] as List<dynamic>?)
              ?.map((e) => CustomerAddressModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}
