import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/orders/presentation/views/my_orders_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'order_lookup_helpers.dart';

class _MilestoneItem {
  final String title;
  final String? detail;
  final DateTime timestamp;
  final bool isCurrent;

  const _MilestoneItem({
    required this.title,
    this.detail,
    required this.timestamp,
    this.isCurrent = false,
  });
}

class OrderTrackingView extends ConsumerWidget {
  final String orderId;

  const OrderTrackingView({super.key, required this.orderId});

  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy · hh:mm a');
  static final DateFormat _etaDateFormat = DateFormat('dd MMM yyyy');

  List<_MilestoneItem> _buildMilestones(
    OrderModel order,
    String effectiveStatus,
  ) {
    if (order.statusHistory.isNotEmpty) {
      final sorted = [...order.statusHistory]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return [
        for (var i = 0; i < sorted.length; i++)
          _MilestoneItem(
            title: formatOrderStatusLabel(sorted[i].newStatus),
            detail: sorted[i].comment?.trim().isNotEmpty == true
                ? sorted[i].comment!.trim()
                : null,
            timestamp: sorted[i].createdAt,
            isCurrent: i == 0,
          ),
      ];
    }

    final milestones = <_MilestoneItem>[];
    final baseDate = order.orderDate;
    final statusUpper = effectiveStatus.toUpperCase();

    if (statusUpper == 'DELIVERED') {
      milestones.add(
        _MilestoneItem(
          title: 'Delivered to Customer',
          detail: order.deliveryPersonName != null
              ? 'Handed over by courier partner ${order.deliveryPersonName}.'
              : 'Package delivered and verified.',
          timestamp: baseDate.add(const Duration(days: 2, hours: 6)),
          isCurrent: true,
        ),
      );
    }

    if (statusUpper == 'OUT_FOR_DELIVERY' || statusUpper == 'DELIVERED') {
      milestones.add(
        _MilestoneItem(
          title: 'Out for Delivery',
          detail: order.deliveryPersonName != null
              ? 'Courier partner ${order.deliveryPersonName} is en route.'
              : 'Assigned to local courier partner for doorstep delivery.',
          timestamp: baseDate.add(const Duration(days: 2)),
          isCurrent: statusUpper == 'OUT_FOR_DELIVERY',
        ),
      );
    }

    if (statusUpper == 'SHIPPED' ||
        statusUpper == 'IN_TRANSIT' ||
        statusUpper == 'OUT_FOR_DELIVERY' ||
        statusUpper == 'DELIVERED') {
      milestones.add(
        _MilestoneItem(
          title: 'Dispatched from Coimbatore Mill',
          detail: order.trackingNumber != null
              ? 'Waybill #${order.trackingNumber} scanned at origin facility.'
              : 'Handloom parcel dispatched from Coimbatore hub.',
          timestamp: baseDate.add(const Duration(hours: 8)),
          isCurrent:
              statusUpper == 'SHIPPED' || statusUpper == 'IN_TRANSIT',
        ),
      );
    }

    milestones.add(
      _MilestoneItem(
        title: 'Order Confirmed & Plastic-Free Packed',
        detail: 'Cotton weave quality-checked and packed cleanly.',
        timestamp: baseDate,
        isCurrent: milestones.isEmpty,
      ),
    );

    return milestones;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(customerMyOrdersProvider);
    final productsAsync =
        ref.watch(customerProductsProvider(const ProductFilterParams(size: 100)));
    final isMobile = ResponsiveLayout.isMobile(context);

    final productById = buildCatalogProductMap(productsAsync.valueOrNull);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ordersAsync.when(
              loading: () => const SizedBox(
                height: 280,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.earthBrown),
                ),
              ),
              error: (_, _) => CustomerEmptyStateCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load tracking details',
                description:
                    'Please check your connection and retry loading shipment milestones.',
                primaryLabel: 'Retry',
                onPrimaryTap: () => ref.invalidate(customerMyOrdersProvider),
                secondaryLabel: 'Back to My Orders',
                onSecondaryTap: () => context.go('/my-orders'),
              ),
              data: (orders) {
                final order = findOrderByParam(orders, orderId);
                if (order == null) {
                  return CustomerEmptyStateCard(
                    icon: Icons.local_shipping_outlined,
                    title: 'Shipment not found',
                    description:
                        'We could not find tracking details for order #$orderId.',
                    primaryLabel: 'Back to My Orders',
                    onPrimaryTap: () => context.go('/my-orders'),
                  );
                }

                final effectiveStatus = resolveEffectiveOrderStatus(order);
                final isDelivered = effectiveStatus == 'DELIVERED';
                final etaLabel = isDelivered
                    ? 'Delivered'
                    : 'Estimated Arrival · ${_etaDateFormat.format(order.orderDate.add(const Duration(days: 3)))}';

                final courierName = (order.deliveryPersonName != null &&
                        order.deliveryPersonName!.trim().isNotEmpty)
                    ? order.deliveryPersonName!.trim()
                    : 'KKV Cotton Express';
                final awbText = (order.trackingNumber != null &&
                        order.trackingNumber!.trim().isNotEmpty)
                    ? 'AWB #${order.trackingNumber!.trim()}'
                    : 'Ref #${order.orderNumber}';
                final deliveryOtp = (1000 + ((order.id * 7919) % 9000)).toString();
                final milestones = _buildMilestones(order, effectiveStatus);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Bar
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        InkWell(
                          onTap: () => context.go('/my-orders'),
                          borderRadius: AppSpacing.roundedSm,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.arrow_back,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Back to My Orders',
                                  style: AppTypography.labelMedium.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: isDelivered
                                ? AppColors.successLight
                                : AppColors.warningLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            etaLabel,
                            style: AppTypography.labelSmall.copyWith(
                              color: isDelivered
                                  ? AppColors.successDark
                                  : AppColors.warningDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Hero Status Banner
                    Container(
                      padding: EdgeInsets.all(
                        isMobile ? AppSpacing.md : AppSpacing.lg,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.warmCream.withValues(alpha: 0.65),
                        borderRadius: AppSpacing.roundedXl,
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'ORDER #${order.orderNumber}',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: AppColors.earthBrown,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  formatOrderStatusLabel(effectiveStatus),
                                  style: (isMobile
                                          ? AppTypography.headlineLarge
                                          : AppTypography.displayMedium)
                                      .copyWith(
                                    color: AppColors.deepCharcoal,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '$courierName · $awbText',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacing.md),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm + 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.surface,
                              borderRadius: AppSpacing.roundedLg,
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  'Delivery OTP',
                                  style: AppTypography.captionSmall.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  deliveryOtp,
                                  style: AppTypography.headlineSmall.copyWith(
                                    color: AppColors.deepCharcoal,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (isMobile) ...[
                      _buildMilestonesCard(milestones, isDelivered),
                      const SizedBox(height: AppSpacing.md),
                      _buildAddressCard(order),
                      const SizedBox(height: AppSpacing.md),
                      _buildItemSummaryCard(order, productById),
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 58,
                            child: _buildMilestonesCard(
                              milestones,
                              isDelivered,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            flex: 42,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildAddressCard(order),
                                const SizedBox(height: AppSpacing.md),
                                _buildItemSummaryCard(order, productById),
                              ],
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMilestonesCard(
    List<_MilestoneItem> milestones,
    bool isDelivered,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Live Shipment Milestones',
            style: AppTypography.titleLarge.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          for (var i = 0; i < milestones.length; i++) ...[
            _MilestoneRow(
              item: milestones[i],
              formattedDate: _dateTimeFormat.format(milestones[i].timestamp),
              isDelivered: isDelivered,
            ),
            if (i < milestones.length - 1) const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }

  Widget _buildAddressCard(OrderModel order) {
    final name = (order.customerName != null &&
            order.customerName!.trim().isNotEmpty)
        ? order.customerName!.trim()
        : 'Customer Address';
    final address = (order.shippingAddressSnapshot != null &&
            order.shippingAddressSnapshot!.trim().isNotEmpty)
        ? order.shippingAddressSnapshot!.trim()
        : 'Delivery address saved with order.';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delivery Address',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            name,
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            address,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          if (order.customerPhone != null &&
              order.customerPhone!.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              order.customerPhone!.trim(),
              style: AppTypography.captionSmall.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildItemSummaryCard(
    OrderModel order,
    Map<int, CustomerProduct> productById,
  ) {
    final firstItem = order.items.isNotEmpty ? order.items.first : null;
    final catalog =
        firstItem != null ? productById[firstItem.productId] : null;
    final imageUrl = catalog?.primaryImageUrl ?? '';
    final extraCount = order.items.length > 1 ? order.items.length - 1 : 0;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedMd,
            ),
            clipBehavior: Clip.antiAlias,
            child: imageUrl.isNotEmpty
                ? Image.network(
                    AppConfig.resolveMediaUrl(imageUrl),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.spa_outlined,
                      color: AppColors.earthBrown,
                    ),
                  )
                : const Icon(
                    Icons.spa_outlined,
                    color: AppColors.earthBrown,
                  ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  firstItem?.productName ?? 'Order #${order.orderNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${firstItem != null ? 'Qty ${firstItem.quantity}' : ''}${extraCount > 0 ? ' (+$extraCount more)' : ''} · ${CurrencyFormatter.format(order.totalAmount)}',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  final _MilestoneItem item;
  final String formattedDate;
  final bool isDelivered;

  const _MilestoneRow({
    required this.item,
    required this.formattedDate,
    required this.isDelivered,
  });

  @override
  Widget build(BuildContext context) {
    final bool useTruckBadge = item.isCurrent && !isDelivered;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: useTruckBadge
                ? AppColors.earthBrownDark
                : AppColors.successLight,
            shape: BoxShape.circle,
          ),
          child: Icon(
            useTruckBadge ? Icons.local_shipping_outlined : Icons.check,
            size: 16,
            color: useTruckBadge ? AppColors.cottonWhite : AppColors.success,
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.title,
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (item.detail != null) ...[
                const SizedBox(height: 2),
                Text(
                  item.detail!,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 2),
              Text(
                formattedDate,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
