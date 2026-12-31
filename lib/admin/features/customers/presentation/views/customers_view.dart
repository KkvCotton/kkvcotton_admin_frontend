import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_filter_bar.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_row_actions_menu.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/customers/data/models/customer_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/customers/presentation/providers/customer_provider.dart';

class CustomersView extends ConsumerWidget {
  const CustomersView({super.key});

  static const Map<int, TableColumnWidth> _customerColumnWidths = {
    0: FlexColumnWidth(2.2),
    1: FlexColumnWidth(1.2),
    2: FlexColumnWidth(1.3),
    3: FlexColumnWidth(1.0),
    4: FlexColumnWidth(1.25),
    5: FlexColumnWidth(0.95),
    6: FixedColumnWidth(64),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final customersAsync = ref.watch(customersListProvider);
    final filter = ref.watch(customerFilterProvider);

    return AdminLayout(
      title: 'Customer Directory',
      subtitle: 'View verified buyers, registered phone accounts, and shopping activity',
      breadcrumbs: const ['KKV Cotton', 'Users', 'Customers'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFilterBar(
            searchField: AppSearchField(
              hint: 'Search by name, email, or mobile...',
              initialValue: filter.search,
              onSearch: (val) {
                ref.read(customerFilterProvider.notifier).state = filter
                    .copyWith(search: val, page: 0);
              },
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          customersAsync.when(
            loading: () => AppDataTable<CustomerModel>(
              minWidth: 840,
              columnSpacing: 14,
              columnWidths: _customerColumnWidths,
              columns: _buildColumns(),
              rows: const [],
              isLoading: true,
              tableTitle: 'Registered Customers',
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.refresh(customersListProvider),
            ),
            data: (pagedData) => AppDataTable<CustomerModel>(
              minWidth: 840,
              columnSpacing: 14,
              tableTitle: 'Registered Customers',
              columnWidths: _customerColumnWidths,
              columns: _buildColumns(),
              rows: [
                for (final cust in pagedData.content)
                  _buildRow(context, ref, cust),
              ],
              currentPage: pagedData.page,
              totalPages: pagedData.totalPages,
              totalElements: pagedData.totalElements,
              pageSize: pagedData.size > 0 ? pagedData.size : filter.size,
              onPageChanged: (newPage) {
                ref.read(customerFilterProvider.notifier).state = filter
                    .copyWith(page: newPage);
              },
              onPageSizeChanged: (newSize) {
                ref.read(customerFilterProvider.notifier).state = filter
                    .copyWith(size: newSize, page: 0);
              },
              emptyTitle: 'No Customers Found',
              emptyMessage: 'No registered customer accounts were found matching your criteria.',
            ),
          ),
        ],
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('Customer')),
      DataColumn(label: Text('Contact Phone')),
      DataColumn(label: Text('Registration Date')),
      DataColumn(label: Text('Total Orders')),
      DataColumn(label: Text('Purchase Amount')),
      DataColumn(label: Text('Status')),
      DataColumn(label: Text('Actions')),
    ];
  }

  DataRow _buildRow(
    BuildContext context,
    WidgetRef ref,
    CustomerModel customer,
  ) {
    return DataRow(
      cells: [
        // Name & Email
        DataCell(
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: AppColors.warmCream,
                child: Text(
                  customer.firstName.isNotEmpty
                      ? customer.firstName[0].toUpperCase()
                      : 'C',
                  style: AppTypography.avatarInitials.copyWith(
                    color: AppColors.deepCharcoal,
                  ),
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
                      customer.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.tableCellBold,
                    ),
                    Text(
                      customer.email,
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

        // Phone
        DataCell(Text(customer.phoneNumber, style: AppTypography.codeMedium)),

        // Registration Date
        DataCell(
          Text(
            DateFormatter.formatDate(customer.createdAt),
            style: AppTypography.tableCellSecondary,
          ),
        ),

        // Total Orders
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedSm,
            ),
            child: Text(
              '${customer.totalOrders} orders',
              style: AppTypography.captionBold,
            ),
          ),
        ),

        // Purchase Amount
        DataCell(
          Text(
            CurrencyFormatter.format(customer.totalSpent),
            style: AppTypography.tableCellBold,
          ),
        ),

        // Status
        DataCell(AppStatusBadge.active(customer.active)),

        // Actions
        DataCell(
          Center(
            child: AdminRowActionsMenu(
              items: [
                AdminRowActionItem(
                  label: 'View Profile & Orders',
                  icon: Icons.visibility_outlined,
                  onTap: () => context.go('/admin/customers/${customer.id}'),
                ),
                AdminRowActionItem(
                  label: customer.active
                      ? 'Deactivate Customer'
                      : 'Activate Customer',
                  icon: customer.active
                      ? Icons.visibility_off_outlined
                      : Icons.check_circle_outline,
                  isDestructive: customer.active,
                  onTap: () async {
                    final repo = ref.read(customerRepositoryProvider);
                    try {
                      await repo.toggleCustomerStatus(
                        customer.id,
                        !customer.active,
                      );
                      ref.invalidate(customersListProvider);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Failed to update status: $e'),
                          ),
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
