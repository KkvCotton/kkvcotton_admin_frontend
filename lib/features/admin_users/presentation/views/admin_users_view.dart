import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/features/auth/data/models/admin_profile_model.dart';
import 'package:kkvcotton_admin_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/features/admin_users/presentation/providers/admin_user_provider.dart';
import 'admin_user_form_dialog.dart';

class AdminUsersView extends ConsumerWidget {
  const AdminUsersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final usersAsync = ref.watch(adminUsersListProvider);
    final filter = ref.watch(adminUserFilterProvider);
    final rolesAsync = ref.watch(systemRolesProvider);

    return AdminLayout(
      title: 'Administrative Staff Management',
      subtitle: 'Provision system operators, assign privileged operational roles, and audit login access',
      breadcrumbs: const ['KKV Cotton', 'Security', 'Staff Users'],
      primaryAction: AppButton(
        text: 'Add Staff Member',
        icon: Icons.person_add_outlined,
        onPressed: () async {
          final roles = rolesAsync.asData?.value ?? [];
          final created = await AdminUserFormDialog.show(
            context,
            availableRoles: roles,
            onSave: (data) async {
              await ref.read(adminUserRepositoryProvider).createAdminUser(data);
              ref.invalidate(adminUsersListProvider);
            },
          );
          if (created == true && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Staff user account created successfully.')),
            );
          }
        },
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: usersAsync.when(
        loading: () => AppDataTable<AdminProfileModel>(
          columns: _buildColumns(),
          rows: const [],
          isLoading: true,
          tableTitle: 'Administrative Staff',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(adminUsersListProvider),
        ),
        data: (pagedData) => AppDataTable<AdminProfileModel>(
          tableTitle: 'Administrative Staff',
          searchWidget: AppSearchField(
            hint: 'Search by staff username or email...',
            initialValue: filter.search,
            width: 280,
            onSearch: (val) {
              ref.read(adminUserFilterProvider.notifier).state = filter.copyWith(search: val, page: 0);
            },
          ),
          headerAction: AppButton(
            text: 'Add Staff Member',
            icon: Icons.person_add_outlined,
            onPressed: () async {
              final roles = rolesAsync.asData?.value ?? [];
              final created = await AdminUserFormDialog.show(
                context,
                availableRoles: roles,
                onSave: (data) async {
                  final repo = ref.read(adminUserRepositoryProvider);
                  await repo.createAdminUser(data);
                },
              );
              if (created == true) {
                ref.invalidate(adminUsersListProvider);
              }
            },
          ),
          columns: _buildColumns(),
          rows: [
            for (final user in pagedData.content)
              _buildRow(context, ref, user, rolesAsync.asData?.value ?? []),
          ],
          currentPage: pagedData.page,
          totalPages: pagedData.totalPages,
          totalElements: pagedData.totalElements,
          pageSize: pagedData.size,
          onPageChanged: (newPage) {
            ref.read(adminUserFilterProvider.notifier).state = filter.copyWith(page: newPage);
          },
          emptyTitle: 'No Staff Accounts Found',
          emptyMessage: 'No administrative staff accounts were found.',
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('STAFF USER')),
      DataColumn(label: Text('ASSIGNED ROLES')),
      DataColumn(label: Text('CONTACT PHONE')),
      DataColumn(label: Text('LAST LOGIN')),
      DataColumn(label: Text('STATUS')),
      DataColumn(label: Text('ACTIONS')),
    ];
  }

  DataRow _buildRow(BuildContext context, WidgetRef ref, AdminProfileModel user, List roles) {
    return DataRow(
      cells: [
        // Name & Username
        DataCell(
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.earthBrown,
                child: Text(
                  user.firstName.isNotEmpty ? user.firstName[0].toUpperCase() : 'A',
                  style: AppTypography.avatarInitials,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.fullName, style: AppTypography.tableCellBold),
                  Text('${user.username} • ${user.email}', style: AppTypography.caption),
                ],
              ),
            ],
          ),
        ),

        // Roles Badges
        DataCell(
          Wrap(
            spacing: 4,
            runSpacing: 2,
            children: [
              for (final r in user.roles)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: AppSpacing.roundedSm,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Text(
                    r.replaceFirst('ROLE_', ''),
                    style: AppTypography.labelSmall.copyWith(fontSize: 10, fontWeight: FontWeight.bold, color: AppColors.deepCharcoal),
                  ),
                ),
            ],
          ),
        ),

        // Phone
        DataCell(
          Text(user.phoneNumber ?? '—', style: AppTypography.tableCellSecondary),
        ),

        // Last Login
        DataCell(
          Text(DateFormatter.formatDateTime(user.lastLoginAt), style: AppTypography.tableCellSecondary),
        ),

        // Status
        DataCell(AppStatusBadge.active(user.active)),

        // Actions
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'Edit Staff Permissions',
                onPressed: () async {
                  final rolesList = await ref.read(systemRolesProvider.future);
                  if (context.mounted) {
                    final updated = await AdminUserFormDialog.show(
                      context,
                      existingUser: user,
                      availableRoles: rolesList,
                      onSave: (data) async {
                        final repo = ref.read(adminUserRepositoryProvider);
                        await repo.updateAdminUser(user.id, data);
                      },
                    );
                    if (updated == true) {
                      ref.invalidate(adminUsersListProvider);
                    }
                  }
                },
              ),
              IconButton(
                icon: Icon(
                  user.active ? Icons.toggle_on : Icons.toggle_off,
                  size: 24,
                  color: user.active ? AppColors.success : AppColors.textTertiary,
                ),
                tooltip: user.active ? 'Deactivate Access' : 'Activate Access',
                onPressed: () async {
                  final repo = ref.read(adminUserRepositoryProvider);
                  try {
                    await repo.toggleAdminStatus(user.id, !user.active);
                    ref.invalidate(adminUsersListProvider);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to update status: $e')),
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
