import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_account_shell.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

export 'order_detail_view.dart';
export 'order_tracking_view.dart';
export 'order_return_view.dart';

final customerMyOrdersProvider = FutureProvider.autoDispose<List<OrderModel>>((
  ref,
) async {
  final auth = ref.watch(customerAuthProvider);
  if (!auth.isAuthenticated) {
    return [];
  }
  final client = ref.watch(customerApiClientProvider);
  final response = await client.getPaged<OrderModel>(
    ApiEndpoints.customerOrders,
    queryParameters: {'page': 0, 'size': 25},
    fromJson: (item) => OrderModel.fromJson(item as Map<String, dynamic>),
  );
  return response.data?.content ?? [];
});

enum _OrderTabFilter { all, inTransit, delivered }

class MyOrdersView extends ConsumerStatefulWidget {
  const MyOrdersView({super.key});

  @override
  ConsumerState<MyOrdersView> createState() => _MyOrdersViewState();
}

class _MyOrdersViewState extends ConsumerState<MyOrdersView> {
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  _OrderTabFilter _filter = _OrderTabFilter.all;

  String _effectiveStatus(OrderModel order) {
    if (order.deliveryStatus != null &&
        order.deliveryStatus!.trim().isNotEmpty) {
      return order.deliveryStatus!.trim().toUpperCase();
    }
    return order.orderStatus.trim().toUpperCase();
  }

  bool _isDelivered(OrderModel order) =>
      _effectiveStatus(order) == 'DELIVERED' ||
      order.orderStatus.trim().toUpperCase() == 'DELIVERED';

  bool _isCancelledOrReturned(OrderModel order) {
    final s = order.orderStatus.trim().toUpperCase();
    return s == 'CANCELLED' || s == 'RETURNED';
  }

  bool _isInTransit(OrderModel order) =>
      !_isDelivered(order) && !_isCancelledOrReturned(order);

  String _formatStatusLabel(String status) {
    return status
        .split('_')
        .where((s) => s.isNotEmpty)
        .map((w) => w[0].toUpperCase() + w.substring(1).toLowerCase())
        .join(' ');
  }

  void _buyAgain(OrderModel order, Map<int, CustomerProduct> productById) {
    if (order.items.isEmpty) {
      context.go('/products');
      return;
    }
    final cartNotifier = ref.read(cartProvider.notifier);
    for (final item in order.items) {
      final catalog = productById[item.productId];
      cartNotifier.addItem(
        CartItem(
          productId: item.productId,
          name: item.productName,
          slug: catalog?.slug ?? 'product-${item.productId}',
          unitPrice: item.unitPrice > 0
              ? item.unitPrice
              : (catalog?.price ?? item.totalPrice),
          imageUrl: catalog?.primaryImageUrl ?? '',
          quantity: item.quantity,
          stockQuantity: catalog?.stockQuantity ?? 10,
          fabricInfo:
              catalog?.fabricComposition ??
              (item.attributes ?? '100% Pure Cotton'),
          lotCode: catalog?.lotCode,
        ),
      );
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Added items from #${order.orderNumber} to cart',
            style: AppTypography.bodySmall.copyWith(color: AppColors.cottonWhite),
          ),
          backgroundColor: AppColors.deepCharcoal,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
          persist: false,
          action: SnackBarAction(
            label: 'View Cart',
            textColor: AppColors.naturalBeige,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              context.push('/cart');
            },
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(customerAuthProvider);
    final ordersAsync = ref.watch(customerMyOrdersProvider);
    final productsAsync = ref.watch(
      customerProductsProvider(const ProductFilterParams(size: 100)),
    );
    final isMobile = ResponsiveLayout.isMobile(context);

    final productById = <int, CustomerProduct>{
      for (final p in productsAsync.valueOrNull ?? const <CustomerProduct>[])
        p.id: p,
    };

    return CustomerAccountShell(
      activeSection: CustomerAccountSection.orders,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: InkWell(
              onTap: () => context.go('/profile'),
              borderRadius: AppSpacing.roundedSm,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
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
                      'Back to My Profile',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          // Header Row
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'My Orders',
                    style:
                        (isMobile
                                ? AppTypography.headlineLarge
                                : AppTypography.displayMedium)
                            .copyWith(
                              color: AppColors.deepCharcoal,
                              fontWeight: FontWeight.w700,
                            ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Track live deliveries, download GST invoices, or inspect cotton batch passports.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/addresses'),
                icon: const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.deepCharcoal,
                ),
                label: Text(
                  'Manage Addresses',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.deepCharcoal,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          if (!auth.isAuthenticated)
            CustomerEmptyStateCard(
              icon: Icons.receipt_long_outlined,
              title: 'Sign in to view your orders',
              description: 'Track active Coimbatore loom dispatches, view GST invoices, and inspect lot passports for past purchases.',
              primaryLabel: 'Sign In',
              onPrimaryTap: () => context.push('/login?redirect=/my-orders'),
              secondaryLabel: 'Browse Catalog',
              onSecondaryTap: () => context.go('/products'),
            )
          else
            ordersAsync.when(
              loading: () => const SizedBox(
                height: 260,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.earthBrown),
                ),
              ),
              error: (_, _) => CustomerEmptyStateCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load your orders',
                description: 'We could not retrieve your order history right now. Please check your connection and try again.',
                primaryLabel: 'Retry',
                onPrimaryTap: () => ref.invalidate(customerMyOrdersProvider),
                secondaryLabel: 'Browse Products',
                onSecondaryTap: () => context.go('/products'),
              ),
              data: (orders) {
                final inTransitCount = orders.where(_isInTransit).length;
                final deliveredCount = orders.where(_isDelivered).length;

                final filteredOrders = switch (_filter) {
                  _OrderTabFilter.all => orders,
                  _OrderTabFilter.inTransit =>
                    orders.where(_isInTransit).toList(),
                  _OrderTabFilter.delivered =>
                    orders.where(_isDelivered).toList(),
                };

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Filter Pills
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        _OrderTabPill(
                          label: 'All Orders (${orders.length})',
                          selected: _filter == _OrderTabFilter.all,
                          onTap: () =>
                              setState(() => _filter = _OrderTabFilter.all),
                        ),
                        _OrderTabPill(
                          label: 'In Transit ($inTransitCount)',
                          selected: _filter == _OrderTabFilter.inTransit,
                          onTap: () => setState(
                            () => _filter = _OrderTabFilter.inTransit,
                          ),
                        ),
                        _OrderTabPill(
                          label: 'Delivered ($deliveredCount)',
                          selected: _filter == _OrderTabFilter.delivered,
                          onTap: () => setState(
                            () => _filter = _OrderTabFilter.delivered,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    const SizedBox(height: AppSpacing.lg),

                    if (filteredOrders.isEmpty)
                      CustomerEmptyStateCard(
                        icon: Icons.shopping_bag_outlined,
                        title: orders.isEmpty
                            ? 'No orders placed yet'
                            : 'No orders in this filter',
                        description: orders.isEmpty
                            ? 'Explore our traceable organic cotton textiles woven in Coimbatore to place your first order.'
                            : 'Switch back to All Orders to view your full purchase history.',
                        primaryLabel: orders.isEmpty
                            ? 'Shop Cotton Collection'
                            : 'Show All Orders',
                        onPrimaryTap: () {
                          if (orders.isEmpty) {
                            context.go('/products');
                          } else {
                            setState(() => _filter = _OrderTabFilter.all);
                          }
                        },
                      )
                    else
                      Column(
                        children: [
                          for (var i = 0; i < filteredOrders.length; i++) ...[
                            _CustomerOrderCard(
                              order: filteredOrders[i],
                              productById: productById,
                              dateFormat: _dateFormat,
                              isDelivered: _isDelivered(filteredOrders[i]),
                              isCancelledOrReturned: _isCancelledOrReturned(
                                filteredOrders[i],
                              ),
                              statusLabel: _formatStatusLabel(
                                _effectiveStatus(filteredOrders[i]),
                              ),
                              isMobile: isMobile,
                              onOpenDetail: () => context.push(
                                '/my-orders/${filteredOrders[i].id}',
                              ),
                              onTrackDelivery: () => context.push(
                                '/my-orders/${filteredOrders[i].id}/track',
                              ),
                              onReturnExchange: () => context.push(
                                '/my-orders/${filteredOrders[i].id}/return',
                              ),
                              onBuyAgain: () =>
                                  _buyAgain(filteredOrders[i], productById),
                            ),
                            if (i < filteredOrders.length - 1)
                              const SizedBox(height: AppSpacing.md),
                          ],
                        ],
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _OrderTabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OrderTabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.earthBrownDark
              : AppColors.warmCream.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: selected ? AppColors.cottonWhite : AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _CustomerOrderCard extends StatelessWidget {
  final OrderModel order;
  final Map<int, CustomerProduct> productById;
  final DateFormat dateFormat;
  final bool isDelivered;
  final bool isCancelledOrReturned;
  final String statusLabel;
  final bool isMobile;
  final VoidCallback onOpenDetail;
  final VoidCallback onTrackDelivery;
  final VoidCallback onReturnExchange;
  final VoidCallback onBuyAgain;

  const _CustomerOrderCard({
    required this.order,
    required this.productById,
    required this.dateFormat,
    required this.isDelivered,
    required this.isCancelledOrReturned,
    required this.statusLabel,
    required this.isMobile,
    required this.onOpenDetail,
    required this.onTrackDelivery,
    required this.onReturnExchange,
    required this.onBuyAgain,
  });

  @override
  Widget build(BuildContext context) {
    final firstItem = order.items.isNotEmpty ? order.items.first : null;
    final matchedProduct = firstItem != null
        ? productById[firstItem.productId]
        : null;
    final imageUrl = matchedProduct?.primaryImageUrl ?? '';
    final lotCode = matchedProduct?.lotCode;
    final hasLot = lotCode != null && lotCode.trim().isNotEmpty;

    final Color badgeBg;
    final Color badgeFg;
    if (isDelivered) {
      badgeBg = AppColors.successLight;
      badgeFg = AppColors.successDark;
    } else if (isCancelledOrReturned) {
      badgeBg = AppColors.errorLight;
      badgeFg = AppColors.error;
    } else {
      badgeBg = AppColors.warningLight;
      badgeFg = AppColors.warningDark;
    }

    final titleText = firstItem != null
        ? firstItem.productName
        : 'Order #${order.orderNumber}';
    final extraCount = order.items.length > 1 ? order.items.length - 1 : 0;
    final metaParts = <String>[
      if (firstItem?.attributes != null &&
          firstItem!.attributes!.trim().isNotEmpty)
        firstItem.attributes!.trim(),
      if (firstItem != null) 'Qty ${firstItem.quantity}',
      if (extraCount > 0) '+$extraCount more item${extraCount == 1 ? '' : 's'}',
    ];

    final Widget actionButton;
    final viewDetailsButton = OutlinedButton(
      onPressed: onOpenDetail,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.deepCharcoal,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 11,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
      ),
      child: Text(
        'View Details',
        style: AppTypography.labelMedium.copyWith(
          color: AppColors.deepCharcoal,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    if (isDelivered) {
      actionButton = Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          OutlinedButton(
            onPressed: onReturnExchange,
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.deepCharcoal,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 11,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedMd,
              ),
            ),
            child: Text(
              'Return / Exchange',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          viewDetailsButton,
          ElevatedButton(
            onPressed: onBuyAgain,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.earthBrownDark,
              foregroundColor: AppColors.cottonWhite,
              elevation: 0,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 11,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedMd,
              ),
            ),
            child: Text(
              'Buy Again',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.cottonWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    } else if (isCancelledOrReturned) {
      actionButton = viewDetailsButton;
    } else {
      actionButton = Wrap(
        spacing: AppSpacing.xs,
        runSpacing: AppSpacing.xs,
        children: [
          viewDetailsButton,
          ElevatedButton.icon(
            onPressed: onTrackDelivery,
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
                vertical: 11,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedMd,
              ),
            ),
          ),
        ],
      );
    }

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedLg,
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpenDetail,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Warm Cream Top Metadata Header
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: BoxDecoration(
                color: AppColors.warmCream.withValues(alpha: 0.65),
                border: const Border(
                  bottom: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.lg,
                runSpacing: AppSpacing.sm,
                children: [
                  Wrap(
                    spacing: AppSpacing.xl,
                    runSpacing: AppSpacing.sm,
                    children: [
                      _OrderHeaderMetric(
                        label: 'Order ID',
                        value: '#${order.orderNumber}',
                      ),
                      _OrderHeaderMetric(
                        label: 'Placed On',
                        value: dateFormat.format(order.orderDate),
                      ),
                      _OrderHeaderMetric(
                        label: 'Total',
                        value: CurrencyFormatter.format(order.totalAmount),
                      ),
                    ],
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
                      statusLabel,
                      style: AppTypography.labelSmall.copyWith(
                        color: badgeFg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Order Item Summary Body
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 60,
                    height: 60,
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
                          titleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleLarge.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (metaParts.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            metaParts.join(' · '),
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                        if (hasLot) ...[
                          const SizedBox(height: 3),
                          InkWell(
                            onTap: () => context.push(
                              '/traceability?q=${Uri.encodeComponent(lotCode.trim())}',
                            ),
                            child: Text(
                              'Lot #${lotCode.trim()} Passport',
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColors.earthBrownDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                        if (isMobile) ...[
                          const SizedBox(height: AppSpacing.sm),
                          actionButton,
                        ],
                      ],
                    ),
                  ),
                  if (!isMobile) ...[
                    const SizedBox(width: AppSpacing.md),
                    actionButton,
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderHeaderMetric extends StatelessWidget {
  final String label;
  final String value;

  const _OrderHeaderMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            color: AppColors.textTertiary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.titleMedium.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
