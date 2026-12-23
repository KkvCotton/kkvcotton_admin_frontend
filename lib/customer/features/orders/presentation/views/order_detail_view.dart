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

class OrderDetailView extends ConsumerWidget {
  final String orderId;

  const OrderDetailView({super.key, required this.orderId});

  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');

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
                title: 'Unable to load order details',
                description:
                    'Please check your connection and retry loading this order.',
                primaryLabel: 'Retry',
                onPrimaryTap: () => ref.invalidate(customerMyOrdersProvider),
                secondaryLabel: 'Back to My Orders',
                onSecondaryTap: () => context.go('/my-orders'),
              ),
              data: (orders) {
                final order = findOrderByParam(orders, orderId);
                if (order == null) {
                  return CustomerEmptyStateCard(
                    icon: Icons.receipt_long_outlined,
                    title: 'Order not found',
                    description:
                        'We could not find order #$orderId in your account history.',
                    primaryLabel: 'Back to My Orders',
                    onPrimaryTap: () => context.go('/my-orders'),
                    secondaryLabel: 'Browse Catalog',
                    onSecondaryTap: () => context.go('/products'),
                  );
                }

                final effectiveStatus = resolveEffectiveOrderStatus(order);
                final isDelivered = effectiveStatus == 'DELIVERED';
                final isCancelled =
                    order.orderStatus.trim().toUpperCase() == 'CANCELLED' ||
                    order.orderStatus.trim().toUpperCase() == 'RETURNED';

                final badgeBg = isDelivered
                    ? AppColors.successLight
                    : (isCancelled
                        ? AppColors.errorLight
                        : AppColors.warningLight);
                final badgeFg = isDelivered
                    ? AppColors.successDark
                    : (isCancelled ? AppColors.error : AppColors.warningDark);

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Back & Status Row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                            color: badgeBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            formatOrderStatusLabel(effectiveStatus),
                            style: AppTypography.labelSmall.copyWith(
                              color: badgeFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    // Order Title & Track CTA Row
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order #${order.orderNumber}',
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
                              'Placed on ${_dateFormat.format(order.orderDate)} · Paid via ${order.paymentMethod}',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(
                          height: 40,
                          child: ElevatedButton.icon(
                            onPressed: () =>
                                context.push('/my-orders/${order.id}/track'),
                            icon: const Icon(
                              Icons.local_shipping_outlined,
                              size: 16,
                              color: AppColors.cottonWhite,
                            ),
                            label: Text(
                              'Track Delivery',
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.cottonWhite,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.earthBrownDark,
                              foregroundColor: AppColors.cottonWhite,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.md,
                              ),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.roundedMd,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (isMobile) ...[
                      _buildItemsAndSummaryCard(context, order, productById),
                      const SizedBox(height: AppSpacing.md),
                      _buildShippingAddressCard(order),
                      const SizedBox(height: AppSpacing.md),
                      _buildNeedHelpCard(context, order),
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 62,
                            child: _buildItemsAndSummaryCard(
                              context,
                              order,
                              productById,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            flex: 38,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _buildShippingAddressCard(order),
                                const SizedBox(height: AppSpacing.md),
                                _buildNeedHelpCard(context, order),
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

  Widget _buildItemsAndSummaryCard(
    BuildContext context,
    OrderModel order,
    Map<int, CustomerProduct> productById,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Items in this Order',
            style: AppTypography.titleLarge.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < order.items.length; i++) ...[
            _OrderItemLine(
              item: order.items[i],
              catalogProduct: productById[order.items[i].productId],
            ),
            if (i < order.items.length - 1)
              const Divider(height: AppSpacing.lg, color: AppColors.divider),
          ],
          const Divider(height: AppSpacing.xl, color: AppColors.divider),
          _BreakdownRow(
            label: 'Item Subtotal',
            value: CurrencyFormatter.format(order.subtotal),
          ),
          if (order.discountAmount > 0)
            _BreakdownRow(
              label: 'Promo Discount',
              value: '- ${CurrencyFormatter.format(order.discountAmount)}',
              accent: true,
            ),
          _BreakdownRow(
            label: 'Shipping',
            value: order.shippingCharge == 0
                ? 'Free'
                : CurrencyFormatter.format(order.shippingCharge),
            accent: order.shippingCharge == 0,
          ),
          if (order.taxAmount > 0)
            _BreakdownRow(
              label: 'Tax / GST',
              value: CurrencyFormatter.format(order.taxAmount),
            ),
          const Divider(height: AppSpacing.lg, color: AppColors.divider),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Paid',
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                CurrencyFormatter.format(order.totalAmount),
                style: AppTypography.headlineSmall.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildShippingAddressCard(OrderModel order) {
    final name = (order.customerName != null &&
            order.customerName!.trim().isNotEmpty)
        ? order.customerName!.trim()
        : 'Customer Delivery Address';
    final address = (order.shippingAddressSnapshot != null &&
            order.shippingAddressSnapshot!.trim().isNotEmpty)
        ? order.shippingAddressSnapshot!.trim()
        : 'Delivery address recorded on order.';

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
            'Shipping Address',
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
        ],
      ),
    );
  }

  Widget _buildNeedHelpCard(BuildContext context, OrderModel order) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.6),
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Need Help?',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '15-day hassle-free exchange or return on unwashed cotton textiles.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 40,
            child: OutlinedButton(
              onPressed: () => context.push('/my-orders/${order.id}/return'),
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.surface,
                foregroundColor: AppColors.deepCharcoal,
                side: const BorderSide(color: AppColors.border),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.roundedMd,
                ),
              ),
              child: Text(
                'Request Return / Exchange',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderItemLine extends StatelessWidget {
  final OrderItemModel item;
  final CustomerProduct? catalogProduct;

  const _OrderItemLine({
    required this.item,
    required this.catalogProduct,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = catalogProduct?.primaryImageUrl ?? '';
    final lotCode = catalogProduct?.lotCode;
    final hasLot = lotCode != null && lotCode.trim().isNotEmpty;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 58,
          height: 58,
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
                item.productName,
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${item.attributes != null && item.attributes!.trim().isNotEmpty ? '${item.attributes} · ' : ''}Qty ${item.quantity}',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (hasLot) ...[
                const SizedBox(height: 3),
                InkWell(
                  onTap: () => context.push(
                    '/traceability?q=${Uri.encodeComponent(lotCode.trim())}',
                  ),
                  child: Text(
                    'Inspect Lot #${lotCode.trim()} Passport',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.earthBrownDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Text(
          CurrencyFormatter.format(item.totalPrice),
          style: AppTypography.titleMedium.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String value;
  final bool accent;

  const _BreakdownRow({
    required this.label,
    required this.value,
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodySmall.copyWith(
              color: accent ? AppColors.success : AppColors.deepCharcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
