import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/presentation/providers/order_provider.dart';

class OrdersView extends ConsumerWidget {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final ordersAsync = ref.watch(ordersListProvider);
    final filter = ref.watch(orderFilterProvider);

    return AdminLayout(
      title: 'Order Administration',
      subtitle: 'Track incoming buyer orders, packing dispatches, fulfillment transitions, and customer cancellations',
      breadcrumbs: const ['KKV Cotton', 'Sales', 'Orders'],
      primaryAction: OutlinedButton.icon(
        onPressed: () => ref.invalidate(ordersListProvider),
        icon: const Icon(Icons.refresh, size: 17),
        label: const Text('Refresh'),
        style: OutlinedButton.styleFrom(
          backgroundColor: AppColors.surface,
          foregroundColor: AppColors.deepCharcoal,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: AppTypography.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.deepCharcoal,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppSpacing.roundedMd,
          ),
        ),
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: ordersAsync.when(
        loading: () => AppDataTable<OrderModel>(
          columnWidths: const {
            0: IntrinsicColumnWidth(),
            1: FlexColumnWidth(2.5),
            2: IntrinsicColumnWidth(),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
            6: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: const [],
          isLoading: true,
          tableTitle: 'Customer Orders',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(ordersListProvider),
        ),
        data: (pagedData) => AppDataTable<OrderModel>(
          tableTitle: 'Customer Orders',
          searchWidget: AppSearchField(
            hint: 'Search by order # (e.g. ORD-)...',
            initialValue: filter.search,
            width: 280,
            onSearch: (val) {
              ref.read(orderFilterProvider.notifier).state = filter.copyWith(search: val, page: 0);
            },
          ),
          filterWidget: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Order status filter
              AppDropdown<String?>(
                value: filter.orderStatus,
                hint: 'All Order Statuses',
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Order Statuses')),
                  DropdownMenuItem(value: 'PENDING', child: Text('Pending')),
                  DropdownMenuItem(value: 'CONFIRMED', child: Text('Confirmed')),
                  DropdownMenuItem(value: 'PROCESSING', child: Text('Processing')),
                  DropdownMenuItem(value: 'PACKED', child: Text('Packed')),
                  DropdownMenuItem(value: 'SHIPPED', child: Text('Shipped')),
                  DropdownMenuItem(value: 'OUT_FOR_DELIVERY', child: Text('Out for Delivery')),
                  DropdownMenuItem(value: 'DELIVERED', child: Text('Delivered')),
                  DropdownMenuItem(value: 'CANCELLED', child: Text('Cancelled')),
                ],
                onChanged: (val) {
                  ref.read(orderFilterProvider.notifier).state = filter.copyWith(
                    orderStatus: val,
                    clearOrderStatus: val == null,
                    page: 0,
                  );
                },
              ),
              const SizedBox(width: AppSpacing.sm),
              // Payment status filter
              AppDropdown<String?>(
                value: filter.paymentStatus,
                hint: 'All Payments',
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Payments')),
                  DropdownMenuItem(value: 'CAPTURED', child: Text('Paid / Captured')),
                  DropdownMenuItem(value: 'PENDING', child: Text('Payment Pending')),
                  DropdownMenuItem(value: 'FAILED', child: Text('Failed')),
                  DropdownMenuItem(value: 'REFUNDED', child: Text('Refunded')),
                ],
                onChanged: (val) {
                  ref.read(orderFilterProvider.notifier).state = filter.copyWith(
                    paymentStatus: val,
                    clearPaymentStatus: val == null,
                    page: 0,
                  );
                },
              ),
            ],
          ),
          columnWidths: const {
            0: IntrinsicColumnWidth(),
            1: FlexColumnWidth(2.5),
            2: IntrinsicColumnWidth(),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
            6: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: [
            for (final order in pagedData.content)
              _buildRow(context, ref, order),
          ],
          currentPage: pagedData.page,
          totalPages: pagedData.totalPages,
          totalElements: pagedData.totalElements,
          pageSize: pagedData.size,
          onPageChanged: (newPage) {
            ref.read(orderFilterProvider.notifier).state = filter.copyWith(page: newPage);
          },
          emptyTitle: 'No Orders Found',
          emptyMessage: 'No orders were found matching your current filter criteria.',
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('Order #')),
      DataColumn(label: Text('Customer')),
      DataColumn(label: Text('Order Date')),
      DataColumn(label: Text('Total Amount')),
      DataColumn(label: Text('Payment Status')),
      DataColumn(label: Text('Order Status')),
      DataColumn(label: Text('Actions')),
    ];
  }

  DataRow _buildRow(BuildContext context, WidgetRef ref, OrderModel order) {
    return DataRow(
      cells: [
        // Order #
        DataCell(
          InkWell(
            onTap: () => context.go('/admin/orders/${order.id}'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: AppSpacing.roundedSm,
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                order.orderNumber,
                style: AppTypography.codeMedium.copyWith(fontWeight: FontWeight.bold, color: AppColors.earthBrown),
              ),
            ),
          ),
        ),

        // Customer
        DataCell(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.customerName ?? 'Customer #${order.customerId}',
                style: AppTypography.tableCellBold,
              ),
              if (order.customerPhone != null)
                Text(
                  order.customerPhone!,
                  style: AppTypography.caption,
                ),
            ],
          ),
        ),

        // Order Date
        DataCell(
          Text(DateFormatter.formatDateTime(order.orderDate), style: AppTypography.tableCellSecondary),
        ),

        // Total
        DataCell(
          Text(
            CurrencyFormatter.format(order.totalAmount),
            style: AppTypography.tableCellBold,
          ),
        ),

        // Payment Status
        DataCell(AppStatusBadge(status: order.paymentStatus)),

        // Order Status
        DataCell(AppStatusBadge(status: order.orderStatus)),

        // Actions
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'View Order Details',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () => context.go('/admin/orders/${order.id}'),
              ),
              if (order.orderStatus != 'CANCELLED' && order.orderStatus != 'DELIVERED')
                IconButton(
                  icon: const Icon(Icons.cancel_outlined, size: 18, color: AppColors.error),
                  tooltip: 'Cancel Order',
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: const EdgeInsets.all(4),
                  onPressed: () async {
                    final reasonController = TextEditingController();
                    final confirmed = await AppConfirmationDialog.show(
                      context,
                      title: 'Cancel Order ${order.orderNumber}',
                      message: 'Please provide a mandatory cancellation reason. The order status will transition to CANCELLED.',
                      confirmLabel: 'Confirm Cancellation',
                      isDestructive: true,
                      contentExtra: AppTextField(
                        label: 'Cancellation Reason *',
                        hint: 'e.g. Customer requested cancellation, fabric unavailable...',
                        controller: reasonController,
                        maxLines: 2,
                      ),
                    );

                    if (confirmed == true && reasonController.text.trim().isNotEmpty && context.mounted) {
                      final repo = ref.read(orderRepositoryProvider);
                      try {
                        await repo.cancelOrder(order.id, reason: reasonController.text.trim());
                        ref.invalidate(ordersListProvider);
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(backgroundColor: AppColors.error, content: Text('Cancellation failed: $e')),
                          );
                        }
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
