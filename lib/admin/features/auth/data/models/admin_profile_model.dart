class AdminProfileModel {
  final int id;
  final String username;
  final String email;
  final String firstName;
  final String? lastName;
  final String? phoneNumber;
  final bool active;
  final DateTime? lastLoginAt;
  final List<String> roles;

  const AdminProfileModel({
    required this.id,
    required this.username,
    required this.email,
    required this.firstName,
    this.lastName,
    this.phoneNumber,
    required this.active,
    this.lastLoginAt,
    required this.roles,
  });

  String get fullName => lastName != null && lastName!.isNotEmpty
      ? '$firstName $lastName'
      : firstName;

  bool get isSuperAdmin => roles.contains('ROLE_SUPER_ADMIN');

  factory AdminProfileModel.fromJson(Map<String, dynamic> json) {
    return AdminProfileModel(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      firstName: json['firstName'] as String? ?? '',
      lastName: json['lastName'] as String?,
      phoneNumber: json['phoneNumber'] as String?,
      active: json['active'] as bool? ?? true,
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.tryParse(json['lastLoginAt'].toString())
          : null,
      roles: (json['roles'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      'firstName': firstName,
      'lastName': lastName,
      'phoneNumber': phoneNumber,
      'active': active,
      'lastLoginAt': lastLoginAt?.toIso8601String(),
      'roles': roles,
    };
  }
}
