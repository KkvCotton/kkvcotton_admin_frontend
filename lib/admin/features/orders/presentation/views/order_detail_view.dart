import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/presentation/providers/order_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class OrderDetailView extends ConsumerStatefulWidget {
  final int orderId;

  const OrderDetailView({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailView> createState() => _OrderDetailViewState();
}

class _OrderDetailViewState extends ConsumerState<OrderDetailView> {
  static const List<String> _fulfillmentPipeline = [
    'PENDING',
    'CONFIRMED',
    'PROCESSING',
    'PACKED',
    'SHIPPED',
    'OUT_FOR_DELIVERY',
    'DELIVERED',
  ];

  static final NumberFormat _inrInteger = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimal = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final DateFormat _placedDateFormat = DateFormat('dd MMM yyyy, HH:mm');

  final TextEditingController _trackingController = TextEditingController();
  String? _selectedState;
  int? _syncedOrderId;
  String? _syncedOrderStatus;
  bool _isUpdating = false;

  @override
  void dispose() {
    _trackingController.dispose();
    super.dispose();
  }

  String _formatInr(double amount) {
    if ((amount - amount.roundToDouble()).abs() < 0.005) {
      return _inrInteger.format(amount.round());
    }
    return _inrDecimal.format(amount);
  }

  String _formatPlacedDate(DateTime orderDate) {
    final ist = orderDate.toUtc().add(const Duration(hours: 5, minutes: 30));
    return 'Placed ${_placedDateFormat.format(ist)} IST';
  }

  String _statusDropdownLabel(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return 'Pending';
      case 'CONFIRMED':
        return 'Confirmed';
      case 'PROCESSING':
        return 'Processing';
      case 'PACKED':
        return 'Processing (Packed)';
      case 'SHIPPED':
        return 'Shipped';
      case 'OUT_FOR_DELIVERY':
        return 'Out for Delivery';
      case 'DELIVERED':
        return 'Delivered';
      case 'CANCELLED':
        return 'Cancelled';
      case 'RETURN_REQUESTED':
        return 'Return Requested';
      case 'RETURNED':
        return 'Returned';
      case 'REFUNDED':
        return 'Refunded';
      default:
        return status;
    }
  }

  String _statusBadgeLabel(String status) {
    switch (status.toUpperCase()) {
      case 'PENDING':
        return 'Pending';
      case 'CONFIRMED':
        return 'Confirmed';
      case 'PROCESSING':
        return 'Processing';
      case 'PACKED':
        return 'Packed';
      case 'SHIPPED':
        return 'Shipped';
      case 'OUT_FOR_DELIVERY':
        return 'Out for Delivery';
      case 'DELIVERED':
        return 'Delivered';
      case 'CANCELLED':
        return 'Cancelled';
      case 'RETURN_REQUESTED':
        return 'Return Requested';
      case 'RETURNED':
        return 'Returned';
      case 'REFUNDED':
        return 'Refunded';
      default:
        return status;
    }
  }

  String _paymentPillLabel(OrderModel order) {
    final payment = order.paymentStatus.toUpperCase();
    final paymentWord = switch (payment) {
      'PAID' || 'CAPTURED' => 'Paid',
      'REFUNDED' => 'Refunded',
      'PARTIALLY_REFUNDED' => 'Partial Refund',
      'FAILED' => 'Failed',
      _ => 'Pending',
    };

    final methodRaw = order.paymentMethod.trim();
    if (methodRaw.isEmpty) return paymentWord;
    final upperMethod = methodRaw.toUpperCase();
    final formattedMethod = switch (upperMethod) {
      'UPI' => 'UPI',
      'COD' => 'COD',
      'RAZORPAY' => 'Razorpay',
      'CARD' => 'Card',
      'NETBANKING' => 'NetBanking',
      _ =>
        '${methodRaw[0].toUpperCase()}${methodRaw.substring(1).toLowerCase()}',
    };
    return '$paymentWord • $formattedMethod';
  }

  String _extractTrackingFallback(OrderModel order) {
    if (order.trackingNumber != null &&
        order.trackingNumber!.trim().isNotEmpty) {
      return order.trackingNumber!.trim();
    }
    for (final hist in order.statusHistory.reversed) {
      final comment = hist.comment ?? '';
      final match = RegExp(
        r'Tracking\s*ID\s*:\s*([A-Za-z0-9\-_]+)',
        caseSensitive: false,
      ).firstMatch(comment);
      if (match != null && match.group(1) != null) {
        return match.group(1)!;
      }
    }
    return '';
  }

  void _syncOrderFields(OrderModel order) {
    final normalizedStatus = order.orderStatus.toUpperCase();
    if (_syncedOrderId != order.id || _syncedOrderStatus != normalizedStatus) {
      _syncedOrderId = order.id;
      _syncedOrderStatus = normalizedStatus;
      _selectedState = normalizedStatus;
      final resolvedTracking = _extractTrackingFallback(order);
      if (resolvedTracking.isNotEmpty || _trackingController.text.isEmpty) {
        _trackingController.text = resolvedTracking;
      }
    }
  }

  Future<void> _handleUpdateStatus(OrderModel order) async {
    final currentStatus = order.orderStatus.toUpperCase();
    final targetStatus = (_selectedState ?? currentStatus).toUpperCase();
    final tracking = _trackingController.text.trim();

    if (currentStatus == 'CANCELLED' || currentStatus == 'REFUNDED') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warningDark,
          content: Text('Terminal orders cannot change fulfillment state.'),
        ),
      );
      return;
    }

    final currentIdx = _fulfillmentPipeline.indexOf(currentStatus);
    final targetIdx = _fulfillmentPipeline.indexOf(targetStatus);

    if (targetStatus != currentStatus &&
        (currentIdx == -1 || targetIdx == -1 || targetIdx < currentIdx)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.warningDark,
          content: Text(
            'Cannot revert order from ${_statusBadgeLabel(currentStatus)} to ${_statusBadgeLabel(targetStatus)}.',
          ),
        ),
      );
      return;
    }

    setState(() => _isUpdating = true);
    try {
      final repo = ref.read(orderRepositoryProvider);
      if (targetStatus == currentStatus) {
        final comment = tracking.isNotEmpty
            ? 'Updated Courier Tracking ID: $tracking'
            : 'Fulfillment record updated via Admin Portal';
        await repo.updateOrderStatus(
          widget.orderId,
          newStatus: currentStatus,
          comment: comment,
          trackingNumber: tracking.isNotEmpty ? tracking : null,
        );
      } else {
        for (int idx = currentIdx + 1; idx <= targetIdx; idx++) {
          final stepStatus = _fulfillmentPipeline[idx];
          final isFinalStep = idx == targetIdx;
          final stepComment = isFinalStep && tracking.isNotEmpty
              ? 'Updated via Admin Portal • Tracking ID: $tracking'
              : 'Status advanced via Admin Portal';
          await repo.updateOrderStatus(
            widget.orderId,
            newStatus: stepStatus,
            comment: stepComment,
            trackingNumber:
                isFinalStep && tracking.isNotEmpty ? tracking : null,
          );
        }
      }

      _syncedOrderStatus = null;
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(ordersListProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: Text(
              'Order updated to ${_statusBadgeLabel(targetStatus)}.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to update order: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _handleCancelOrder() async {
    final reasonController = TextEditingController();
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Cancel Order & Restore Stock',
      message:
          'Provide a cancellation reason. Inventory stock will be restored automatically and any paid settlement will be eligible for refund.',
      confirmLabel: 'Cancel Order',
      isDestructive: true,
      contentExtra: AppTextField(
        label: 'Cancellation Reason *',
        hint: 'e.g. Customer requested cancellation before dispatch',
        controller: reasonController,
        maxLines: 2,
      ),
    );

    final reason = reasonController.text.trim();
    reasonController.dispose();

    if (confirmed != true || !mounted) return;
    if (reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warningDark,
          content: Text('Please enter a cancellation reason.'),
        ),
      );
      return;
    }

    setState(() => _isUpdating = true);
    try {
      final repo = ref.read(orderRepositoryProvider);
      await repo.cancelOrder(widget.orderId, reason: reason);
      _syncedOrderStatus = null;
      ref.invalidate(orderDetailProvider(widget.orderId));
      ref.invalidate(ordersListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.deepCharcoal,
            content: Text('Order cancelled and inventory restored.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Cancellation failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final orderAsync = ref.watch(orderDetailProvider(widget.orderId));
    final order = orderAsync.valueOrNull;

    final displayOrderNumber = order != null
        ? order.orderNumber.replaceFirst(RegExp(r'^#'), '')
        : '${widget.orderId}';

    return AdminLayout(
      title: 'Order #$displayOrderNumber',
      subtitle:
          'Review line items, verify Razorpay settlement, and advance fulfillment state.',
      breadcrumbs: ['KKV Cotton', 'Orders', '#$displayOrderNumber'],
      backLabel: 'Back to Orders',
      onBack: () => context.go('/admin/orders'),
      topRightLabel: order != null ? _formatPlacedDate(order.orderDate) : null,
      primaryAction: order != null ? _buildHeaderStatusPills(order) : null,
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: orderAsync.when(
        loading: () => const LoadingIndicator(
          message: 'Loading order record from backend...',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(orderDetailProvider(widget.orderId)),
        ),
        data: (loadedOrder) {
          _syncOrderFields(loadedOrder);
          return _buildBody(context, loadedOrder);
        },
      ),
    );
  }

  Widget _buildHeaderStatusPills(OrderModel order) {
    final statusUpper = order.orderStatus.toUpperCase();
    final (Color orderBg, Color orderFg) = switch (statusUpper) {
      'DELIVERED' => (AppColors.successLight, AppColors.successDark),
      'CANCELLED' || 'FAILED' || 'REFUNDED' => (
        AppColors.errorLight,
        AppColors.errorDark,
      ),
      'CONFIRMED' || 'SHIPPED' || 'OUT_FOR_DELIVERY' => (
        AppColors.warmCream,
        AppColors.earthBrownDark,
      ),
      _ => (AppColors.warningLight, AppColors.warningDark),
    };

    final paymentUpper = order.paymentStatus.toUpperCase();
    final (Color payBg, Color payFg) = switch (paymentUpper) {
      'PAID' || 'CAPTURED' => (AppColors.successLight, AppColors.successDark),
      'FAILED' || 'REFUNDED' || 'PARTIALLY_REFUNDED' => (
        AppColors.errorLight,
        AppColors.errorDark,
      ),
      _ => (AppColors.warningLight, AppColors.warningDark),
    };

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        _HeaderPill(
          label: _statusBadgeLabel(order.orderStatus),
          bgColor: orderBg,
          textColor: orderFg,
        ),
        _HeaderPill(
          label: _paymentPillLabel(order),
          bgColor: payBg,
          textColor: payFg,
        ),
      ],
    );
  }

  Widget _buildBody(BuildContext context, OrderModel order) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 960;
        final leftColumn = _buildLeftColumn(context, order);
        final rightColumn = _buildRightColumn(context, order);

        if (isWide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 65, child: leftColumn),
              const SizedBox(width: AppSpacing.lg),
              Expanded(flex: 35, child: rightColumn),
            ],
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            leftColumn,
            const SizedBox(height: AppSpacing.md),
            rightColumn,
          ],
        );
      },
    );
  }

  Widget _buildLeftColumn(BuildContext context, OrderModel order) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildLineItemsCard(order),
        const SizedBox(height: AppSpacing.md),
        _buildCustomerAndAddressRow(order),
      ],
    );
  }

  Widget _buildLineItemsCard(OrderModel order) {
    final itemCountText = order.items.length == 1
        ? '1 item'
        : '${order.items.length} items';
    final hasExtraCharges = order.taxAmount > 0 || order.discountAmount > 0;
    final totalLabel =
        order.paymentStatus.toUpperCase() == 'PAID' ||
                order.paymentStatus.toUpperCase() == 'CAPTURED'
            ? 'Total Paid'
            : 'Total Amount';

    return _OrderSurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 18,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Order Line Items',
                    style: AppTypography.titleLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ),
                Text(
                  itemCountText,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (order.items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Center(
                child: Text(
                  'No line items attached to this order.',
                  style: AppTypography.bodySmall,
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, tableConstraints) {
                final tableWidth = tableConstraints.maxWidth > 520
                    ? tableConstraints.maxWidth
                    : 520.0;
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: AppColors.warmCream.withValues(alpha: 0.55),
                            border: const Border(
                              top: BorderSide(color: AppColors.borderSubtle),
                              bottom: BorderSide(color: AppColors.borderSubtle),
                            ),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: 11,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                flex: 44,
                                child: Text(
                                  'Product',
                                  style: AppTypography.tableHeader.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 24,
                                child: Text(
                                  'SKU',
                                  style: AppTypography.tableHeader.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 12,
                                child: Text(
                                  'Qty',
                                  textAlign: TextAlign.center,
                                  style: AppTypography.tableHeader.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                              Expanded(
                                flex: 20,
                                child: Text(
                                  'Subtotal',
                                  textAlign: TextAlign.right,
                                  style: AppTypography.tableHeader.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        for (int i = 0; i < order.items.length; i++) ...[
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 44,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: Row(
                                      children: [
                                        _ProductThumbnail(
                                          imageUrl: order.items[i].imageUrl,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                order.items[i].productName,
                                                style: AppTypography
                                                    .tableCellBold
                                                    .copyWith(
                                                      color: AppColors
                                                          .deepCharcoal,
                                                    ),
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              if (order.items[i].attributes !=
                                                      null &&
                                                  order.items[i].attributes!
                                                      .trim()
                                                      .isNotEmpty) ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                  order.items[i].attributes!
                                                      .trim(),
                                                  style: AppTypography.caption,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 24,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      order.items[i].sku,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 12,
                                  child: Text(
                                    '${order.items[i].quantity}',
                                    textAlign: TextAlign.center,
                                    style: AppTypography.bodyMedium.copyWith(
                                      color: AppColors.deepCharcoal,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 20,
                                  child: Text(
                                    _formatInr(order.items[i].totalPrice),
                                    textAlign: TextAlign.right,
                                    style: AppTypography.tableCellBold.copyWith(
                                      color: AppColors.deepCharcoal,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (i < order.items.length - 1)
                            const Divider(
                              height: 1,
                              color: AppColors.borderSubtle,
                            ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.45),
              border: const Border(
                top: BorderSide(color: AppColors.borderSubtle),
              ),
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: 16,
            ),
            child: LayoutBuilder(
              builder: (context, footerConstraints) {
                final summaryWidth = footerConstraints.maxWidth >= 520
                    ? footerConstraints.maxWidth * 0.56
                    : footerConstraints.maxWidth;
                return Align(
                  alignment: Alignment.centerRight,
                  child: SizedBox(
                    width: summaryWidth,
                    child: Column(
                      children: [
                        if (hasExtraCharges) ...[
                          _buildSummaryRow(
                            'Subtotal',
                            _formatInr(order.subtotal),
                          ),
                          if (order.discountAmount > 0) ...[
                            const SizedBox(height: 6),
                            _buildSummaryRow(
                              'Discount',
                              '-${_formatInr(order.discountAmount)}',
                              valueColor: AppColors.success,
                            ),
                          ],
                          if (order.taxAmount > 0) ...[
                            const SizedBox(height: 6),
                            _buildSummaryRow(
                              'Tax (GST)',
                              _formatInr(order.taxAmount),
                            ),
                          ],
                          const SizedBox(height: 6),
                        ],
                        _buildSummaryRow(
                          'Shipping (Coimbatore Express)',
                          _formatInr(order.shippingCharge),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 10),
                          child: Divider(
                            height: 1,
                            color: AppColors.borderSubtle,
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              totalLabel,
                              style: AppTypography.titleLarge.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepCharcoal,
                              ),
                            ),
                            Text(
                              _formatInr(order.totalAmount),
                              style: AppTypography.headlineSmall.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepCharcoal,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, {Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            color: valueColor ?? AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Widget _buildCustomerAndAddressRow(OrderModel order) {
    final customerName =
        (order.customerName != null && order.customerName!.trim().isNotEmpty)
            ? order.customerName!.trim()
            : 'Customer #${order.customerId}';

    final customerCard = _OrderSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Customer',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            customerName,
            style: AppTypography.bodyLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.deepCharcoal,
            ),
          ),
          if (order.customerEmail != null &&
              order.customerEmail!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              order.customerEmail!.trim(),
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
          if (order.customerPhone != null &&
              order.customerPhone!.trim().isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              order.customerPhone!.trim(),
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );

    final addressSnapshot =
        (order.shippingAddressSnapshot != null &&
                order.shippingAddressSnapshot!.trim().isNotEmpty)
            ? order.shippingAddressSnapshot!.trim()
            : 'No shipping address snapshot recorded.';

    final shippingCard = _OrderSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Shipping Address',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            addressSnapshot,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.55,
            ),
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 560) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: customerCard),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: shippingCard),
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            customerCard,
            const SizedBox(height: AppSpacing.md),
            shippingCard,
          ],
        );
      },
    );
  }

  Widget _buildRightColumn(BuildContext context, OrderModel order) {
    final currentUpper = order.orderStatus.toUpperCase();
    final isTerminal =
        currentUpper == 'CANCELLED' || currentUpper == 'REFUNDED';
    final canCancel =
        currentUpper != 'CANCELLED' &&
        currentUpper != 'DELIVERED' &&
        currentUpper != 'RETURNED' &&
        currentUpper != 'REFUNDED';

    final dropdownStates = <String>[
      ..._fulfillmentPipeline,
      if (!_fulfillmentPipeline.contains(currentUpper)) currentUpper,
    ];
    final currentSelected =
        dropdownStates.contains(_selectedState) ? _selectedState : currentUpper;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _OrderSurfaceCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Fulfillment Status',
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Order State',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              AppDropdown<String>(
                value: currentSelected,
                isExpanded: true,
                height: 44,
                items: dropdownStates
                    .map(
                      (status) => DropdownMenuItem<String>(
                        value: status,
                        child: Text(
                          _statusDropdownLabel(status),
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: isTerminal || _isUpdating
                    ? null
                    : (val) {
                        if (val != null) {
                          setState(() => _selectedState = val);
                        }
                      },
              ),
              const SizedBox(height: 14),
              Text(
                'Courier Tracking ID',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _trackingController,
                enabled: !isTerminal && !_isUpdating,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'e.g. BD-992847102IN',
                  hintStyle: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: AppSpacing.roundedMd,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: AppSpacing.roundedMd,
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: AppSpacing.roundedMd,
                    borderSide: const BorderSide(
                      color: AppColors.earthBrown,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 44,
                child: ElevatedButton(
                  onPressed: isTerminal || _isUpdating
                      ? null
                      : () => _handleUpdateStatus(order),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.earthBrownDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    textStyle: AppTypography.labelLarge.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppSpacing.roundedMd,
                    ),
                  ),
                  child: _isUpdating
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('Update Order Status'),
                ),
              ),
            ],
          ),
        ),
        if (canCancel) ...[
          const SizedBox(height: AppSpacing.md),
          _OrderSurfaceCard(
            borderColor: AppColors.errorBorder.withValues(alpha: 0.75),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Cancel & Refund',
                  style: AppTypography.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.errorDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Cancelling before dispatch restores inventory and triggers a full gateway refund.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: _isUpdating ? null : _handleCancelOrder,
                    icon: const Icon(Icons.cancel_outlined, size: 17),
                    label: const Text('Cancel Order'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.errorDark,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      textStyle: AppTypography.labelLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ] else if (currentUpper == 'CANCELLED') ...[
          const SizedBox(height: AppSpacing.md),
          _OrderSurfaceCard(
            borderColor: AppColors.errorBorder.withValues(alpha: 0.75),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order Cancelled',
                  style: AppTypography.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.errorDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  (order.cancellationReason != null &&
                          order.cancellationReason!.trim().isNotEmpty)
                      ? 'Reason: ${order.cancellationReason!.trim()}'
                      : 'Inventory has been restored for this order.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _OrderSurfaceCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;

  const _OrderSurfaceCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: borderColor ?? AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: child,
    );
  }
}

class _HeaderPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _HeaderPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        label,
        style: AppTypography.labelMedium.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  final String? imageUrl;

  const _ProductThumbnail({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final hasUrl = imageUrl != null && imageUrl!.trim().isNotEmpty;
    return Container(
      width: 44,
      height: 44,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: hasUrl
          ? Image.network(
              AppConfig.resolveMediaUrl(imageUrl!),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.inventory_2_outlined,
                  size: 18,
                  color: AppColors.earthBrown,
                ),
              ),
            )
          : const Center(
              child: Icon(
                Icons.inventory_2_outlined,
                size: 18,
                color: AppColors.earthBrown,
              ),
            ),
    );
  }
}
