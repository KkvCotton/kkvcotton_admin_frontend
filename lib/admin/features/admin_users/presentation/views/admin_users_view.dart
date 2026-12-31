import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_filter_bar.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_row_actions_menu.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/data/models/admin_profile_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/admin_users/presentation/providers/admin_user_provider.dart';
import 'admin_user_form_dialog.dart';

class AdminUsersView extends ConsumerWidget {
  const AdminUsersView({super.key});

  static const Map<int, TableColumnWidth> _staffColumnWidths = {
    0: FlexColumnWidth(2.2),
    1: FlexColumnWidth(1.5),
    2: FlexColumnWidth(1.15),
    3: FlexColumnWidth(1.25),
    4: FlexColumnWidth(0.95),
    5: FixedColumnWidth(64),
  };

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
              final repo = ref.read(adminUserRepositoryProvider);
              await repo.createAdminUser(data);
            },
          );
          if (created == true) {
            ref.invalidate(adminUsersListProvider);
          }
        },
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFilterBar(
            searchField: AppSearchField(
              hint: 'Search by staff username or email...',
              initialValue: filter.search,
              onSearch: (val) {
                ref.read(adminUserFilterProvider.notifier).state =
                    filter.copyWith(search: val, page: 0);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          usersAsync.when(
            loading: () => AppDataTable<AdminProfileModel>(
              minWidth: 840,
              columnSpacing: 14,
              columnWidths: _staffColumnWidths,
              columns: _buildColumns(),
              rows: const [],
              isLoading: true,
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.refresh(adminUsersListProvider),
            ),
            data: (pagedData) => AppDataTable<AdminProfileModel>(
              minWidth: 840,
              columnSpacing: 14,
              columnWidths: _staffColumnWidths,
              columns: _buildColumns(),
              rows: [
                for (final user in pagedData.content)
                  _buildRow(context, ref, user, rolesAsync.asData?.value ?? []),
              ],
              currentPage: pagedData.page,
              totalPages: pagedData.totalPages,
              totalElements: pagedData.totalElements,
              pageSize: pagedData.size > 0 ? pagedData.size : filter.size,
              onPageChanged: (newPage) {
                ref.read(adminUserFilterProvider.notifier).state =
                    filter.copyWith(page: newPage);
              },
              onPageSizeChanged: (newSize) {
                ref.read(adminUserFilterProvider.notifier).state =
                    filter.copyWith(size: newSize, page: 0);
              },
              emptyTitle: 'No Staff Accounts Found',
              emptyMessage: 'No administrative staff accounts were found.',
            ),
          ),
        ],
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('Staff Member')),
      DataColumn(label: Text('Assigned Roles')),
      DataColumn(label: Text('Contact Phone')),
      DataColumn(label: Text('Last Login')),
      DataColumn(label: Text('Status')),
      DataColumn(label: Text('Actions')),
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
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tableCellBold,
                    ),
                    Text(
                      '${user.username} • ${user.email}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption,
                    ),
                  ],
                ),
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
                    style: AppTypography.labelSmall.copyWith(fontWeight: FontWeight.bold, color: AppColors.deepCharcoal),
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
          Center(
            child: AdminRowActionsMenu(
              items: [
                AdminRowActionItem(
                  label: 'Edit Permissions',
                  icon: Icons.edit_outlined,
                  onTap: () async {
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
                AdminRowActionItem(
                  label: user.active ? 'Deactivate Access' : 'Activate Access',
                  icon: user.active
                      ? Icons.visibility_off_outlined
                      : Icons.check_circle_outline,
                  isDestructive: user.active,
                  onTap: () async {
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
        ),
      ],
    );
  }
}
