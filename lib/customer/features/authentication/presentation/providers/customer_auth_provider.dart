import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/storage/customer_storage.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';

class CustomerForgotPasswordResult {
  final String identifier;
  final String maskedDestination;
  final int expiresInSeconds;
  final String? devOtp;

  const CustomerForgotPasswordResult({
    required this.identifier,
    required this.maskedDestination,
    required this.expiresInSeconds,
    this.devOtp,
  });

  factory CustomerForgotPasswordResult.fromJson(Map<String, dynamic> json) {
    return CustomerForgotPasswordResult(
      identifier: json['identifier']?.toString() ?? '',
      maskedDestination: json['maskedDestination']?.toString() ?? '',
      expiresInSeconds: (json['expiresInSeconds'] as num?)?.toInt() ?? 900,
      devOtp: json['devOtp']?.toString(),
    );
  }
}

class CustomerAuthState {
  final bool isAuthenticated;
  final bool isLoading;
  final String? errorMessage;
  final int? customerId;
  final String? customerName;
  final String? customerEmail;
  final String? customerPhone;
  final String? preferredWeave;

  const CustomerAuthState({
    this.isAuthenticated = false,
    this.isLoading = false,
    this.errorMessage,
    this.customerId,
    this.customerName,
    this.customerEmail,
    this.customerPhone,
    this.preferredWeave,
  });

  CustomerAuthState copyWith({
    bool? isAuthenticated,
    bool? isLoading,
    String? errorMessage,
    int? customerId,
    String? customerName,
    String? customerEmail,
    String? customerPhone,
    String? preferredWeave,
    bool clearError = false,
  }) {
    return CustomerAuthState(
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerEmail: customerEmail ?? this.customerEmail,
      customerPhone: customerPhone ?? this.customerPhone,
      preferredWeave: preferredWeave ?? this.preferredWeave,
    );
  }
}

class CustomerAuthNotifier extends StateNotifier<CustomerAuthState> {
  final CustomerStorage _storage;
  final CustomerApiClient _apiClient;

  CustomerAuthNotifier(this._storage, this._apiClient)
      : super(const CustomerAuthState()) {
    _initSession();
  }

  void _initSession() {
    final token = _storage.getCustomerToken();
    final profile = _storage.getCustomerProfile();
    if (token != null && token.isNotEmpty) {
      if (!token.contains('.')) {
        // Clear legacy non-JWT dev fallback sessions so real backend auth is used
        _storage.clearCustomerSession();
        return;
      }
      state = state.copyWith(
        isAuthenticated: true,
        customerId: (profile?['id'] as num?)?.toInt(),
        customerName: profile?['name']?.toString() ?? 'KKV Customer',
        customerEmail: profile?['email']?.toString() ?? '',
        customerPhone: profile?['phoneNumber']?.toString() ?? '',
        preferredWeave: profile?['preferredWeave']?.toString(),
      );
    }
  }

  void clearError() {
    if (state.errorMessage != null) {
      state = state.copyWith(clearError: true);
    }
  }

  Future<bool> login(String identifier, String password) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final cleanIdentifier = identifier.trim();
      final res = await _apiClient.post(
        ApiEndpoints.customerLogin,
        data: {
          'identifier': cleanIdentifier,
          'email': cleanIdentifier,
          'password': password,
        },
        fromJson: (json) => json as Map<String, dynamic>,
      );

      if (res.success && res.data != null) {
        final token = res.data!['token']?.toString() ?? '';
        final custData = res.data!['customer'] as Map<String, dynamic>? ?? {};
        final name = custData['name']?.toString() ?? 'Customer';
        final resolvedEmail = custData['email']?.toString() ??
            (cleanIdentifier.contains('@') ? cleanIdentifier : '');
        final phone = custData['phoneNumber']?.toString() ?? '';

        if (token.isEmpty) {
          state = state.copyWith(
            isLoading: false,
            errorMessage: 'Authentication token was not returned by server.',
          );
          return false;
        }

        await _storage.saveCustomerToken(token);
        await _storage.saveCustomerProfile({
          'id': custData['id'],
          'name': name,
          'email': resolvedEmail,
          'phoneNumber': phone,
        });

        state = state.copyWith(
          isAuthenticated: true,
          isLoading: false,
          customerId: (custData['id'] as num?)?.toInt(),
          customerName: name,
          customerEmail: resolvedEmail,
          customerPhone: phone,
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          errorMessage: res.message ?? 'Invalid email or password.',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Authentication failed. Please check credentials.',
      );
      return false;
    }
  }

  Future<bool> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final fullName = '$firstName $lastName'.trim();
      final res = await _apiClient.post(
        ApiEndpoints.customerRegister,
        data: {
          'firstName': firstName,
          'lastName': lastName,
          'email': email.trim(),
          'phoneNumber': phone.trim(),
          'password': password,
        },
        fromJson: (json) => json as Map<String, dynamic>,
      );

      if (!res.success || res.data == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: res.message ?? 'Registration could not be completed. Please try again.',
        );
        return false;
      }

      final token = res.data!['token']?.toString() ?? '';
      final custData = res.data!['customer'] as Map<String, dynamic>? ?? {};
      final resolvedName = custData['name']?.toString() ?? fullName;
      final resolvedEmail = custData['email']?.toString() ?? email.trim();
      final resolvedPhone = custData['phoneNumber']?.toString() ?? phone.trim();

      if (token.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Registration failed: no session token returned.',
        );
        return false;
      }

      await _storage.saveCustomerToken(token);
      await _storage.saveCustomerProfile({
        'id': custData['id'],
        'name': resolvedName,
        'email': resolvedEmail,
        'phoneNumber': resolvedPhone,
      });

      state = state.copyWith(
        isAuthenticated: true,
        isLoading: false,
        customerId: (custData['id'] as num?)?.toInt(),
        customerName: resolvedName,
        customerEmail: resolvedEmail,
        customerPhone: resolvedPhone,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Registration could not be completed. Please try again.',
      );
      return false;
    }
  }

  Future<CustomerForgotPasswordResult?> requestPasswordResetOtp(
    String identifier,
  ) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _apiClient.post(
        ApiEndpoints.customerForgotPassword,
        data: {'identifier': identifier.trim()},
        fromJson: (json) =>
            CustomerForgotPasswordResult.fromJson(json as Map<String, dynamic>),
      );

      if (res.success && res.data != null) {
        state = state.copyWith(isLoading: false);
        return res.data;
      }

      state = state.copyWith(
        isLoading: false,
        errorMessage: res.message ?? 'Could not send verification code.',
      );
      return null;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Unable to send verification code. Please try again.',
      );
      return null;
    }
  }

  Future<bool> resetPasswordWithOtp({
    required String identifier,
    required String otp,
    required String newPassword,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final res = await _apiClient.post(
        ApiEndpoints.customerResetPassword,
        data: {
          'identifier': identifier.trim(),
          'otp': otp.trim(),
          'newPassword': newPassword,
        },
        fromJson: (json) => json,
      );

      if (res.success) {
        state = state.copyWith(isLoading: false);
        return true;
      }

      state = state.copyWith(
        isLoading: false,
        errorMessage: res.message ?? 'Failed to verify code or update password.',
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Password update failed. Please verify your code and retry.',
      );
      return false;
    }
  }

  Future<void> logout() async {
    await _storage.clearCustomerSession();
    state = const CustomerAuthState();
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
    String? email,
    String? preferredWeave,
  }) async {
    final current = _storage.getCustomerProfile() ?? {};
    current['name'] = name;
    current['phoneNumber'] = phone;
    if (email != null) current['email'] = email;
    if (preferredWeave != null) current['preferredWeave'] = preferredWeave;
    await _storage.saveCustomerProfile(current);
    state = state.copyWith(
      customerName: name,
      customerPhone: phone,
      customerEmail: email,
      preferredWeave: preferredWeave,
    );
  }
}

final customerAuthProvider =
    StateNotifierProvider<CustomerAuthNotifier, CustomerAuthState>((ref) {
  final storage = ref.watch(customerStorageProvider);
  final client = ref.watch(customerApiClientProvider);
  return CustomerAuthNotifier(storage, client);
});
