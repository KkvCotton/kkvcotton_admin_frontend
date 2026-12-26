import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/service_status_provider.dart';
import 'package:kkvcotton_admin_frontend/core/storage/token_storage.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/data/models/admin_profile_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/data/repositories/auth_repository.dart';

import 'package:kkvcotton_admin_frontend/core/storage/preferences_provider.dart';
export 'package:kkvcotton_admin_frontend/core/storage/preferences_provider.dart';

final tokenStorageProvider = Provider<TokenStorage>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return TokenStorage(prefs);
});

final sessionExpiredNotifierProvider = StateProvider<int>((ref) => 0);

final apiClientProvider = Provider<ApiClient>((ref) {
  final tokenStorage = ref.watch(tokenStorageProvider);
  return ApiClient(
    tokenStorage: tokenStorage,
    onSessionExpired: () {
      ref.read(sessionExpiredNotifierProvider.notifier).state++;
    },
    onServerReachable: () =>
        ref.read(serviceStatusProvider.notifier).reportServerAvailable(),
    onServerUnreachable: () =>
        ref.read(serviceStatusProvider.notifier).reportServerUnreachable(),
  );
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AuthRepositoryImpl(apiClient);
});

enum AuthStatus { initial, authenticating, authenticated, unauthenticated, error }

class AuthState {
  final AuthStatus status;
  final AdminProfileModel? admin;
  final String? errorMessage;
  final bool isLoading;

  const AuthState({
    required this.status,
    this.admin,
    this.errorMessage,
    this.isLoading = false,
  });

  bool get isAuthenticated => status == AuthStatus.authenticated && admin != null;
  bool get isSuperAdmin => admin?.isSuperAdmin ?? false;

  AuthState copyWith({
    AuthStatus? status,
    AdminProfileModel? admin,
    String? errorMessage,
    bool? isLoading,
  }) {
    return AuthState(
      status: status ?? this.status,
      admin: admin ?? this.admin,
      errorMessage: errorMessage,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository authRepository;
  final TokenStorage tokenStorage;

  AuthNotifier({
    required this.authRepository,
    required this.tokenStorage,
  }) : super(const AuthState(status: AuthStatus.initial)) {
    checkAuthStatus();
  }

  Future<void> checkAuthStatus() async {
    final hasSession = tokenStorage.hasValidSession();
    if (!hasSession) {
      await tokenStorage.clearSession();
      state = state.copyWith(status: AuthStatus.unauthenticated, admin: null);
      return;
    }

    // Try loading cached profile first only when access token is still active
    if (!tokenStorage.isAccessTokenExpired()) {
      final rawProfile = tokenStorage.getAdminProfileRaw();
      if (rawProfile != null) {
        try {
          final cached = AdminProfileModel.fromJson(
              jsonDecode(rawProfile) as Map<String, dynamic>);
          state = state.copyWith(status: AuthStatus.authenticated, admin: cached);
        } catch (_) {}
      }
    }

    // Authoritative check against Spring Boot backend GET /api/v1/auth/me
    try {
      final currentProfile = await authRepository.getCurrentProfile();
      await tokenStorage.saveAdminProfileRaw(jsonEncode(currentProfile.toJson()));
      state = state.copyWith(
        status: AuthStatus.authenticated,
        admin: currentProfile,
      );
    } catch (_) {
      // If fetching fails with 401 or network error without an active session
      if (!tokenStorage.hasValidSession() ||
          tokenStorage.isAccessTokenExpired() ||
          !state.isAuthenticated) {
        state = state.copyWith(status: AuthStatus.unauthenticated, admin: null);
      }
    }
  }

  Future<bool> login({
    required String usernameOrEmail,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);

    try {
      final response = await authRepository.login(
        usernameOrEmail: usernameOrEmail,
        password: password,
      );

      await tokenStorage.saveTokens(
        accessToken: response.accessToken,
        refreshToken: response.refreshToken,
      );
      await tokenStorage.saveAdminProfileRaw(jsonEncode(response.admin.toJson()));

      state = state.copyWith(
        status: AuthStatus.authenticated,
        admin: response.admin,
        isLoading: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        errorMessage: e.toString(),
        isLoading: false,
      );
      return false;
    }
  }

  Future<void> logout() async {
    final refreshToken = tokenStorage.getRefreshToken();
    try {
      await authRepository.logout(refreshToken);
    } catch (_) {
      // Always proceed to clear local credentials
    } finally {
      await tokenStorage.clearSession();
      state = state.copyWith(
        status: AuthStatus.unauthenticated,
        admin: null,
        errorMessage: null,
      );
    }
  }

  void onSessionExpired() {
    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      admin: null,
      errorMessage: 'Your session has expired. Please sign in again.',
    );
  }

  Future<String?> forgotPassword(String email) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      final message = await authRepository.forgotPassword(email);
      state = state.copyWith(isLoading: false);
      return message;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return null;
    }
  }

  Future<bool> resetPassword({
    required String token,
    required String newPassword,
    required String confirmPassword,
  }) async {
    state = state.copyWith(isLoading: true, errorMessage: null);
    try {
      await authRepository.resetPassword(
        token: token,
        newPassword: newPassword,
        confirmPassword: confirmPassword,
      );
      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      return false;
    }
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  final tokenStorage = ref.watch(tokenStorageProvider);

  final notifier = AuthNotifier(
    authRepository: authRepo,
    tokenStorage: tokenStorage,
  );

  // Listen to session expiry events triggered by ApiClient
  ref.listen<int>(sessionExpiredNotifierProvider, (prev, next) {
    if (next > 0) {
      notifier.onSessionExpired();
    }
  });

  return notifier;
});
