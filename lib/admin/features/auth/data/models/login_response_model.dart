import 'admin_profile_model.dart';

class LoginResponseModel {
  final String accessToken;
  final String refreshToken;
  final String tokenType;
  final int expiresInMs;
  final AdminProfileModel admin;

  const LoginResponseModel({
    required this.accessToken,
    required this.refreshToken,
    required this.tokenType,
    required this.expiresInMs,
    required this.admin,
  });

  factory LoginResponseModel.fromJson(Map<String, dynamic> json) {
    return LoginResponseModel(
      accessToken: json['accessToken'] as String? ?? '',
      refreshToken: json['refreshToken'] as String? ?? '',
      tokenType: json['tokenType'] as String? ?? 'Bearer',
      expiresInMs: (json['expiresInMs'] as num?)?.toInt() ?? 0,
      admin: AdminProfileModel.fromJson(
        json['admin'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}
