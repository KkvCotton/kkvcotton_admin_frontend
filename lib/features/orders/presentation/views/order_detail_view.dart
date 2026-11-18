import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/features/orders/presentation/providers/order_provider.dart';

class OrderDetailView extends ConsumerStatefulWidget {
  final int orderId;

  const OrderDetailView({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends ConsumerState<OrderDetailView> {
  bool _isUpdating = false;

  String? _getNextStatus(String currentStatus) {
    switch (currentStatus.toUpperCase()) {
      case 'PENDING':
        return 'CONFIRMED';
      case 'CONFIRMED':
        return 'PROCESSING';
      case 'PROCESSING':
        return 'PACKED';
      case 'PACKED':
        return 'SHIPPED';
      case 'SHIPPED':
        return 'OUT_FOR_DELIVERY';
      case 'OUT_FOR_DELIVERY':
        return 'DELIVERED';
      default:
        return null;
    }
  }

  String _getNextStatusActionLabel(String nextStatus) {
    switch (nextStatus) {
      case 'CONFIRMED':
        return 'Confirm Order';
      case 'PROCESSING':
        return 'Mark in Processing';
      case 'PACKED':
        return 'Mark as Packed';
      case 'SHIPPED':
        return 'Dispatch (Shipped)';
      case 'OUT_FOR_DELIVERY':
        return 'Out for Delivery';
      case 'DELIVERED':
        return 'Mark as Delivered';
      default:
        return 'Advance Status';
    }
  }

  Future<void> _advanceStatus(String nextStatus) async {
    setState(() => _isUpdating = true);
    try {
      final repo = ref.read(orderRepositoryProvider);
      await repo.updateOrderStatus(
        widget.orderId,
        newStatus: nextStatus,
        comment: 'Status advanced via Admin Portal',
      );
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(ordersListProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text('Failed to update status: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _cancelOrder() async {
    final reasonController = TextEditingController();
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Cancel Order',
      message: 'Please provide a mandatory cancellation reason. Stock will be restored to warehouse inventory.',
      confirmLabel: 'Confirm Order Cancellation',
      isDestructive: true,
      contentExtra: AppTextField(
        label: 'Cancellation Reason *',
        hint: 'e.g. Buyer request, Payment discrepancy...',
        controller: reasonController,
        maxLines: 2,
      ),
    );

    if (confirmed == true && reasonController.text.trim().isNotEmpty && mounted) {
      setState(() => _isUpdating = true);
      try {
        final repo = ref.read(orderRepositoryProvider);
        await repo.cancelOrder(widget.orderId, reason: reasonController.text.trim());
        ref.invalidate(orderDetailProvider(widget.orderId));
        ref.invalidate(ordersListProvider);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(backgroundColor: AppColors.error, content: Text('Cancellation failed: $e')),
          );
        }
      } finally {
        if (mounted) setState(() => _isUpdating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final orderAsync = ref.watch(orderDetailProvider(widget.orderId));

    return AdminLayout(
      title: 'Order Details',
      subtitle: 'Order tracking, itemized breakdown, tax/discounts, and historical fulfillment timeline',
      breadcrumbs: ['KKV Cotton', 'Sales', 'Orders', '#${widget.orderId}'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: orderAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading order record from backend...'),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(orderDetailProvider(widget.orderId)),
        ),
        data: (order) {
          final nextStatus = _getNextStatus(order.orderStatus);
          final canCancel = order.orderStatus != 'CANCELLED' && order.orderStatus != 'DELIVERED';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Action Row
              Row(
                children: [
                  AppButton(
                    text: 'Back to Orders',
                    icon: Icons.arrow_back,
                    variant: AppButtonVariant.outline,
                    onPressed: () => context.go('/orders'),
                  ),
                  const Spacer(),
                  if (canCancel) ...[
                    AppButton(
                      text: 'Cancel Order',
                      variant: AppButtonVariant.danger,
                      isLoading: _isUpdating,
                      onPressed: _cancelOrder,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                  if (nextStatus != null)
                    AppButton(
                      text: _getNextStatusActionLabel(nextStatus),
                      icon: Icons.check,
                      isLoading: _isUpdating,
                      onPressed: () => _advanceStatus(nextStatus),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Order Overview Banner
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: AppSpacing.roundedMd,
                        ),
                        child: const Icon(Icons.shopping_bag_outlined, color: AppColors.earthBrown, size: 28),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(order.orderNumber, style: AppTypography.headlineMedium),
                                const SizedBox(width: AppSpacing.md),
                                AppStatusBadge(status: order.orderStatus),
                                const SizedBox(width: AppSpacing.sm),
                                AppStatusBadge(status: order.paymentStatus),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Placed on: ${DateFormatter.formatDateTime(order.orderDate)} • Payment Method: ${order.paymentMethod}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(order.totalAmount),
                        style: AppTypography.displaySmall.copyWith(color: AppColors.earthBrown),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Items and Calculation Table
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Ordered Items (${order.items.length})', style: AppTypography.headlineSmall),
                      const SizedBox(height: AppSpacing.md),
                      Table(
                        columnWidths: const {
                          0: FlexColumnWidth(4),
                          1: FlexColumnWidth(2),
                          2: FlexColumnWidth(2),
                          3: FlexColumnWidth(2),
                        },
                        border: const TableBorder(
                          horizontalInside: BorderSide(color: AppColors.borderSubtle),
                        ),
                        children: [
                          TableRow(
                            decoration: const BoxDecoration(color: AppColors.warmCream),
                            children: [
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text('ITEM DESCRIPTION', style: AppTypography.labelMedium),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text('UNIT PRICE', style: AppTypography.labelMedium),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text('QUANTITY', style: AppTypography.labelMedium),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(12),
                                child: Text('TOTAL', style: AppTypography.labelMedium),
                              ),
                            ],
                          ),
                          for (final item in order.items)
                            TableRow(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.productName, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                                      Text('SKU: ${item.sku}', style: const TextStyle(color: AppColors.textTertiary, fontSize: 11)),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(CurrencyFormatter.format(item.unitPrice), style: const TextStyle(fontSize: 13)),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text('${item.quantity} units', style: const TextStyle(fontSize: 13)),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(CurrencyFormatter.format(item.totalPrice), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      // Cost Summary
                      Align(
                        alignment: Alignment.centerRight,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Column(
                            children: [
                              _buildCostRow('Subtotal', CurrencyFormatter.format(order.subtotal)),
                              if (order.discountAmount > 0)
                                _buildCostRow('Discount', '- ${CurrencyFormatter.format(order.discountAmount)}', color: AppColors.success),
                              _buildCostRow('Tax (GST)', CurrencyFormatter.format(order.taxAmount)),
                              _buildCostRow('Shipping Charges', CurrencyFormatter.format(order.shippingCharge)),
                              const Divider(height: 16),
                              _buildCostRow('Grand Total', CurrencyFormatter.format(order.totalAmount), isTotal: true),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Shipping & Customer Info Card
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Customer & Delivery Address', style: AppTypography.headlineSmall),
                            const SizedBox(height: AppSpacing.md),
                            Text('Name: ${order.customerName ?? "Customer #${order.customerId}"}', style: AppTypography.bodyMedium),
                            if (order.customerEmail != null)
                              Text('Email: ${order.customerEmail}', style: AppTypography.bodySmall),
                            if (order.customerPhone != null)
                              Text('Phone: ${order.customerPhone}', style: AppTypography.bodySmall),
                            const Divider(height: 24),
                            Text('Shipping Address Snapshot:', style: AppTypography.labelMedium),
                            const SizedBox(height: 4),
                            Text(
                              order.shippingAddressSnapshot ?? 'No address snapshot attached',
                              style: AppTypography.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  // Order Timeline
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Status Audit Timeline', style: AppTypography.headlineSmall),
                            const SizedBox(height: AppSpacing.md),
                            if (order.statusHistory.isEmpty)
                              const Text('No status transitions recorded yet.')
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: order.statusHistory.length,
                                separatorBuilder: (_, _) => const SizedBox(height: 12),
                                itemBuilder: (ctx, index) {
                                  final hist = order.statusHistory[index];
                                  return Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 10,
                                        height: 10,
                                        margin: const EdgeInsets.only(top: 4),
                                        decoration: const BoxDecoration(
                                          color: AppColors.earthBrown,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Status: ${hist.newStatus}',
                                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                                            ),
                                            Text(
                                              '${DateFormatter.formatDateTime(hist.createdAt)} • ${hist.updatedBy ?? "System"}',
                                              style: AppTypography.bodySmall,
                                            ),
                                            if (hist.comment != null)
                                              Text(hist.comment!, style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCostRow(String label, String value, {bool isTotal = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: isTotal
                ? AppTypography.titleMedium.copyWith(fontWeight: FontWeight.bold)
                : AppTypography.bodyMedium,
          ),
          Text(
            value,
            style: isTotal
                ? AppTypography.titleLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.earthBrown)
                : AppTypography.bodyMedium.copyWith(color: color ?? AppColors.textPrimary),
          ),
        ],
      ),
    );
  }
}
