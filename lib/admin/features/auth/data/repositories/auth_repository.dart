import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/data/models/admin_profile_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/data/models/login_response_model.dart';

abstract class AuthRepository {
  Future<LoginResponseModel> login({
    required String usernameOrEmail,
    required String password,
  });

  Future<LoginResponseModel> refreshToken(String refreshToken);

  Future<void> logout([String? refreshToken]);

  Future<AdminProfileModel> getCurrentProfile();

  Future<AdminProfileModel> updateProfile({
    required String firstName,
    String? lastName,
    String? phoneNumber,
  });

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  });

  Future<String> forgotPassword(String email);

  Future<void> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  });
}

class AuthRepositoryImpl implements AuthRepository {
  final ApiClient _apiClient;

  AuthRepositoryImpl(this._apiClient);

  @override
  Future<LoginResponseModel> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    final response = await _apiClient.post<LoginResponseModel>(
      ApiEndpoints.login,
      data: {
        'usernameOrEmail': usernameOrEmail,
        'password': password,
      },
      fromJson: (data) => LoginResponseModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<LoginResponseModel> refreshToken(String refreshToken) async {
    final response = await _apiClient.post<LoginResponseModel>(
      ApiEndpoints.refresh,
      data: {'refreshToken': refreshToken},
      fromJson: (data) => LoginResponseModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<void> logout([String? refreshToken]) async {
    await _apiClient.post<void>(
      ApiEndpoints.logout,
      data: refreshToken != null ? {'refreshToken': refreshToken} : null,
    );
  }

  @override
  Future<AdminProfileModel> getCurrentProfile() async {
    final response = await _apiClient.get<AdminProfileModel>(
      ApiEndpoints.me,
      fromJson: (data) => AdminProfileModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<AdminProfileModel> updateProfile({
    required String firstName,
    String? lastName,
    String? phoneNumber,
  }) async {
    final response = await _apiClient.put<AdminProfileModel>(
      ApiEndpoints.me,
      data: {
        'firstName': firstName,
        'lastName': lastName,
        'phoneNumber': phoneNumber,
      },
      fromJson: (data) => AdminProfileModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _apiClient.post<void>(
      ApiEndpoints.changePassword,
      data: {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
    );
  }

  @override
  Future<String> forgotPassword(String email) async {
    final response = await _apiClient.post<String>(
      ApiEndpoints.forgotPassword,
      data: {'email': email},
      fromJson: (data) => data.toString(),
    );
    return response.data ?? response.message ?? 'Password reset link dispatched';
  }

  @override
  Future<void> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    await _apiClient.post<void>(
      ApiEndpoints.resetPassword,
      data: {
        'token': token,
        'newPassword': newPassword,
        'confirmPassword': confirmPassword,
      },
    );
  }
}
