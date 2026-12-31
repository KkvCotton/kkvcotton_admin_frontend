import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_filter_bar.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_row_actions_menu.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/data/models/payment_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/providers/payment_provider.dart';

class PaymentsView extends ConsumerWidget {
  const PaymentsView({super.key});

  static const Map<int, TableColumnWidth> _paymentColumnWidths = {
    0: FlexColumnWidth(0.95),
    1: FlexColumnWidth(1.45),
    2: FlexColumnWidth(0.95),
    3: FlexColumnWidth(1.85),
    4: FlexColumnWidth(1.0),
    5: FlexColumnWidth(1.3),
    6: FixedColumnWidth(64),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final paymentsAsync = ref.watch(paymentsListProvider);
    final filter = ref.watch(paymentFilterProvider);

    return AdminLayout(
      title: 'Payment & Reconciliation Management',
      subtitle: 'Monitor Razorpay online transactions, capture confirmations, settlement reconciliations, and refunds',
      breadcrumbs: const ['KKV Cotton', 'Finance', 'Payments'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFilterBar(
            wideBreakpoint: 760,
            searchField: AppSearchField(
              hint: 'Search by Razorpay ID or Order #...',
              initialValue: filter.search,
              onSearch: (val) {
                ref.read(paymentFilterProvider.notifier).state =
                    filter.copyWith(search: val, page: 0);
              },
            ),
            filters: [
              AdminFilterItem(
                desktopWidth: 205,
                child: AppDropdown<String?>(
                  value: filter.status,
                  hint: 'All Payment Statuses',
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: null,
                      child: Text(
                        'All Payment Statuses',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'CAPTURED',
                      child: Text(
                        'Captured (Paid)',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'PENDING',
                      child: Text('Pending', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'FAILED',
                      child: Text('Failed', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'REFUNDED',
                      child: Text('Refunded', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'PARTIALLY_REFUNDED',
                      child: Text(
                        'Partially Refunded',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    ref.read(paymentFilterProvider.notifier).state =
                        filter.copyWith(status: val, page: 0);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          paymentsAsync.when(
            loading: () => AppDataTable<PaymentModel>(
              minWidth: 860,
              columnSpacing: 14,
              columnWidths: _paymentColumnWidths,
              columns: _buildColumns(),
              rows: const [],
              isLoading: true,
              tableTitle: 'Razorpay Payment Ledger',
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.refresh(paymentsListProvider),
            ),
            data: (pagedData) => AppDataTable<PaymentModel>(
              minWidth: 860,
              columnSpacing: 14,
              tableTitle: 'Razorpay Payment Ledger',
              columnWidths: _paymentColumnWidths,
              columns: _buildColumns(),
              rows: [
                for (final pay in pagedData.content)
                  _buildRow(context, ref, pay),
              ],
              currentPage: pagedData.page,
              totalPages: pagedData.totalPages,
              totalElements: pagedData.totalElements,
              pageSize: pagedData.size > 0 ? pagedData.size : filter.size,
              onPageChanged: (newPage) {
                ref.read(paymentFilterProvider.notifier).state =
                    filter.copyWith(page: newPage);
              },
              onPageSizeChanged: (newSize) {
                ref.read(paymentFilterProvider.notifier).state =
                    filter.copyWith(size: newSize, page: 0);
              },
              emptyTitle: 'No Payments Recorded',
              emptyMessage:
                  'No Razorpay payment records were found matching your criteria.',
            ),
          ),
        ],
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('Payment Ref')),
      DataColumn(label: Text('Order #')),
      DataColumn(label: Text('Amount')),
      DataColumn(label: Text('Razorpay Payment ID')),
      DataColumn(label: Text('Status')),
      DataColumn(label: Text('Date')),
      DataColumn(label: Text('Actions')),
    ];
  }

  DataRow _buildRow(BuildContext context, WidgetRef ref, PaymentModel payment) {
    final canRefund = payment.status == 'CAPTURED' || payment.status == 'PARTIALLY_REFUNDED';

    return DataRow(
      cells: [
        // Internal Payment Ref
        DataCell(
          InkWell(
            onTap: () => context.go('/admin/payments/${payment.id}'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: AppSpacing.roundedSm,
              ),
              child: Text('PAY-${payment.id}', style: AppTypography.codeSmall.copyWith(fontWeight: FontWeight.bold)),
            ),
          ),
        ),

        // Order Number
        DataCell(
          Text(payment.orderNumber ?? 'ORD-${payment.orderId}', style: AppTypography.labelMedium),
        ),

        // Amount
        DataCell(
          Text(CurrencyFormatter.format(payment.amount), style: AppTypography.tableCellBold),
        ),

        // Razorpay Payment ID
        DataCell(
          Text(
            payment.razorpayPaymentId ?? '— (Awaiting checkout)',
            style: AppTypography.codeSmall,
          ),
        ),

        // Status
        DataCell(AppStatusBadge(status: payment.status)),

        // Date
        DataCell(
          Text(DateFormatter.formatDateTime(payment.createdAt), style: AppTypography.tableCellSecondary),
        ),

        // Actions
        DataCell(
          Center(
            child: AdminRowActionsMenu(
              items: [
                AdminRowActionItem(
                  label: 'View Payment Audit',
                  icon: Icons.visibility_outlined,
                  onTap: () => context.go('/admin/payments/${payment.id}'),
                ),
                AdminRowActionItem(
                  label: 'Initiate Refund',
                  icon: Icons.currency_exchange,
                  isDestructive: true,
                  enabled: canRefund,
                  onTap: () =>
                      context.go('/admin/payments/${payment.id}/refund'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
