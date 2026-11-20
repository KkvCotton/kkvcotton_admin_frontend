import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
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
import 'initiate_refund_dialog.dart';

class PaymentsView extends ConsumerWidget {
  const PaymentsView({super.key});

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
      child: paymentsAsync.when(
        loading: () => AppDataTable<PaymentModel>(
          columnWidths: const {
            0: IntrinsicColumnWidth(),
            1: IntrinsicColumnWidth(),
            2: IntrinsicColumnWidth(),
            3: FlexColumnWidth(2.5),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
            6: IntrinsicColumnWidth(),
          },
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
          tableTitle: 'Razorpay Payment Ledger',
          searchWidget: AppSearchField(
            hint: 'Search by Razorpay ID or Order #...',
            initialValue: filter.search,
            width: 280,
            onSearch: (val) {
              ref.read(paymentFilterProvider.notifier).state = filter.copyWith(search: val, page: 0);
            },
          ),
          filterWidget: AppDropdown<String?>(
            value: filter.status,
            hint: 'All Payment Statuses',
            items: const [
              DropdownMenuItem(value: null, child: Text('All Payment Statuses')),
              DropdownMenuItem(value: 'CAPTURED', child: Text('Captured (Paid)')),
              DropdownMenuItem(value: 'PENDING', child: Text('Pending')),
              DropdownMenuItem(value: 'FAILED', child: Text('Failed')),
              DropdownMenuItem(value: 'REFUNDED', child: Text('Refunded')),
              DropdownMenuItem(value: 'PARTIALLY_REFUNDED', child: Text('Partially Refunded')),
            ],
            onChanged: (val) {
              ref.read(paymentFilterProvider.notifier).state = filter.copyWith(status: val, page: 0);
            },
          ),
          columnWidths: const {
            0: IntrinsicColumnWidth(),
            1: IntrinsicColumnWidth(),
            2: IntrinsicColumnWidth(),
            3: FlexColumnWidth(2.5),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
            6: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: [
            for (final pay in pagedData.content)
              _buildRow(context, ref, pay),
          ],
          currentPage: pagedData.page,
          totalPages: pagedData.totalPages,
          totalElements: pagedData.totalElements,
          pageSize: pagedData.size,
          onPageChanged: (newPage) {
            ref.read(paymentFilterProvider.notifier).state = filter.copyWith(page: newPage);
          },
          emptyTitle: 'No Payments Recorded',
          emptyMessage: 'No Razorpay payment records were found matching your criteria.',
        ),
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
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'View Payment Audit Details',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () => context.go('/admin/payments/${payment.id}'),
              ),
              if (canRefund)
                IconButton(
                  icon: const Icon(Icons.currency_exchange, size: 18, color: AppColors.error),
                  tooltip: 'Initiate Refund',
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: const EdgeInsets.all(4),
                  onPressed: () async {
                    final refunded = await InitiateRefundDialog.show(
                      context,
                      payment: payment,
                      onInitiateRefund: (amount, reason) async {
                        final repo = ref.read(paymentRepositoryProvider);
                        await repo.initiateRefund(
                          paymentId: payment.id,
                          orderId: payment.orderId,
                          amount: amount,
                          reason: reason,
                        );
                      },
                    );

                    if (refunded == true) {
                      ref.invalidate(paymentsListProvider);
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
