import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/data/models/admin_profile_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/admin_users/data/repositories/admin_user_repository.dart';

final adminUserRepositoryProvider = Provider<AdminUserRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AdminUserRepositoryImpl(apiClient);
});

class AdminUserFilterState {
  final String search;
  final int page;
  final int size;

  const AdminUserFilterState({
    this.search = '',
    this.page = 0,
    this.size = 10,
  });

  AdminUserFilterState copyWith({
    String? search,
    int? page,
    int? size,
  }) {
    return AdminUserFilterState(
      search: search ?? this.search,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final adminUserFilterProvider = StateProvider<AdminUserFilterState>((ref) => const AdminUserFilterState());

final adminUsersListProvider = FutureProvider.autoDispose<PagedResponse<AdminProfileModel>>((ref) async {
  final repo = ref.watch(adminUserRepositoryProvider);
  final filter = ref.watch(adminUserFilterProvider);
  return repo.getAdminUsers(
    search: filter.search,
    page: filter.page,
    size: filter.size,
  );
});

final systemRolesProvider = FutureProvider.autoDispose<List<SystemRoleModel>>((ref) async {
  final repo = ref.watch(adminUserRepositoryProvider);
  return repo.getAllRoles();
});
