import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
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
      child: customersAsync.when(
        loading: () => AppDataTable<CustomerModel>(
          columnWidths: const {
            0: FlexColumnWidth(2.8),
            1: IntrinsicColumnWidth(),
            2: IntrinsicColumnWidth(),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
            6: IntrinsicColumnWidth(),
          },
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
          tableTitle: 'Registered Customers',
          searchWidget: AppSearchField(
            hint: 'Search by name, email, or mobile...',
            initialValue: filter.search,
            width: 280,
            onSearch: (val) {
              ref.read(customerFilterProvider.notifier).state = filter.copyWith(search: val, page: 0);
            },
          ),
          columnWidths: const {
            0: FlexColumnWidth(2.8),
            1: IntrinsicColumnWidth(),
            2: IntrinsicColumnWidth(),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
            6: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: [
            for (final cust in pagedData.content)
              _buildRow(context, ref, cust),
          ],
          currentPage: pagedData.page,
          totalPages: pagedData.totalPages,
          totalElements: pagedData.totalElements,
          pageSize: pagedData.size,
          onPageChanged: (newPage) {
            ref.read(customerFilterProvider.notifier).state = filter.copyWith(page: newPage);
          },
          emptyTitle: 'No Customers Found',
          emptyMessage: 'No registered customer accounts were found matching your criteria.',
        ),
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

  DataRow _buildRow(BuildContext context, WidgetRef ref, CustomerModel customer) {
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
                  customer.firstName.isNotEmpty ? customer.firstName[0].toUpperCase() : 'C',
                  style: AppTypography.avatarInitials.copyWith(color: AppColors.deepCharcoal),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.fullName,
                    style: AppTypography.tableCellBold,
                  ),
                  Text(
                    customer.email,
                    style: AppTypography.caption,
                  ),
                ],
              ),
            ],
          ),
        ),

        // Phone
        DataCell(
          Text(customer.phoneNumber, style: AppTypography.codeMedium),
        ),

        // Registration Date
        DataCell(
          Text(DateFormatter.formatDate(customer.createdAt), style: AppTypography.tableCellSecondary),
        ),

        // Total Orders
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedSm,
            ),
            child: Text('${customer.totalOrders} orders', style: AppTypography.captionBold),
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
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'View Profile & Orders',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () => context.go('/admin/customers/${customer.id}'),
              ),
              IconButton(
                icon: Icon(
                  customer.active ? Icons.toggle_on : Icons.toggle_off,
                  size: 24,
                  color: customer.active ? AppColors.success : AppColors.textTertiary,
                ),
                tooltip: customer.active ? 'Deactivate Customer' : 'Activate Customer',
                onPressed: () async {
                  final repo = ref.read(customerRepositoryProvider);
                  try {
                    await repo.toggleCustomerStatus(customer.id, !customer.active);
                    ref.invalidate(customersListProvider);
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
