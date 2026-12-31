import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/models/notification_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/data/customer_catalog_repository.dart';
import 'package:kkvcotton_admin_frontend/customer/features/orders/presentation/views/my_orders_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

enum _NotificationFilter { all, ordersAndDelivery, wishlistAndRestocks }

class _CustomerNotificationItem {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  final IconData icon;
  final bool isSuccessStyle;
  final _NotificationFilter category;
  final String actionLabel;
  final String targetRoute;
  final String? imageUrl;

  const _CustomerNotificationItem({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    required this.icon,
    required this.isSuccessStyle,
    required this.category,
    required this.actionLabel,
    required this.targetRoute,
    this.imageUrl,
  });
}

final _latestPassportNotificationProvider =
    FutureProvider.autoDispose<CustomerCottonLotPassport?>((ref) async {
  try {
    return await ref
        .read(customerCatalogRepositoryProvider)
        .getTraceabilityPassport();
  } catch (_) {
    return null;
  }
});

final _storefrontBroadcastsProvider =
    FutureProvider.autoDispose<List<NotificationBroadcastModel>>((ref) async {
  try {
    final res = await ref
        .read(customerApiClientProvider)
        .get<List<NotificationBroadcastModel>>(
          ApiEndpoints.customerNotificationBroadcasts,
          fromJson: (raw) {
            final list = raw as List<dynamic>;
            return list
                .map(
                  (e) => NotificationBroadcastModel.fromJson(
                    e as Map<String, dynamic>,
                  ),
                )
                .toList();
          },
        );
    return res.data ?? const [];
  } catch (_) {
    return const [];
  }
});

class NotificationsView extends ConsumerStatefulWidget {
  const NotificationsView({super.key});

  @override
  ConsumerState<NotificationsView> createState() => _NotificationsViewState();
}

class _NotificationsViewState extends ConsumerState<NotificationsView> {
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy · hh:mm a');

  _NotificationFilter _filter = _NotificationFilter.all;
  Set<String>? _readIdsState;

  Set<String> get _readIds =>
      _readIdsState ??= ref.read(customerStorageProvider).getReadNotificationIds();

  Future<void> _markAllAsRead(List<_CustomerNotificationItem> items) async {
    final ids = items.map((e) => e.id).toList();
    if (ids.isEmpty) return;
    await ref.read(customerStorageProvider).markNotificationsRead(ids);
    if (!mounted) return;
    setState(() {
      _readIdsState = {..._readIds, ...ids};
    });
  }

  Future<void> _openNotification(_CustomerNotificationItem item) async {
    await ref.read(customerStorageProvider).markNotificationsRead([item.id]);
    if (!mounted) return;
    setState(() {
      _readIdsState = {..._readIds, item.id};
    });
    context.push(item.targetRoute);
  }

  String _formatOrderStatus(String raw) {
    return raw
        .split('_')
        .where((part) => part.trim().isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  List<_CustomerNotificationItem> _buildFeed({
    required List<OrderModel> orders,
    required CustomerCottonLotPassport? latestPassport,
    required List<CustomerProduct> catalogProducts,
    required Set<int> wishlistIds,
    required List<NotificationBroadcastModel> broadcasts,
  }) {
    final List<_CustomerNotificationItem> items = [];

    for (final b in broadcasts) {
      final target = (b.targetRoute != null && b.targetRoute!.trim().isNotEmpty)
          ? b.targetRoute!.trim()
          : '/products';
      final isRestockOrOffer =
          b.category == 'RESTOCK' || b.category == 'OFFERS';
      items.add(
        _CustomerNotificationItem(
          id: 'broadcast_${b.id}',
          title: b.title,
          message: b.message,
          timestamp: b.sentAt ?? b.createdAt,
          icon: b.category == 'TRACEABILITY'
              ? Icons.verified_outlined
              : (isRestockOrOffer
                    ? Icons.campaign_outlined
                    : Icons.notifications_active_outlined),
          isSuccessStyle: b.category == 'TRACEABILITY',
          category: isRestockOrOffer
              ? _NotificationFilter.wishlistAndRestocks
              : _NotificationFilter.ordersAndDelivery,
          actionLabel: 'Explore',
          targetRoute: target,
          imageUrl: b.imageUrl,
        ),
      );
    }

    for (final order in orders) {
      final effectiveStatus =
          (order.deliveryStatus != null && order.deliveryStatus!.isNotEmpty)
              ? order.deliveryStatus!.toUpperCase()
              : order.orderStatus.toUpperCase();
      final itemSummary = order.items.isNotEmpty
          ? order.items.first.productName
          : 'Your cotton order';

      final bool isDelivered = effectiveStatus == 'DELIVERED';
      final bool isTransit = effectiveStatus == 'OUT_FOR_DELIVERY' ||
          effectiveStatus == 'SHIPPED' ||
          effectiveStatus == 'IN_TRANSIT';

      final String title;
      final String message;
      final IconData icon;
      final String actionLabel;

      if (isDelivered) {
        title = 'Delivered — Order #${order.orderNumber}';
        message = '$itemSummary was delivered to your saved address.';
        icon = Icons.check_circle_outline;
        actionLabel = 'View Order';
      } else if (isTransit) {
        final label = _formatOrderStatus(effectiveStatus);
        final courierNote = (order.trackingNumber != null &&
                order.trackingNumber!.trim().isNotEmpty)
            ? ' (Tracking: ${order.trackingNumber})'
            : '';
        title = '$label — Order #${order.orderNumber}';
        message = '$itemSummary is in transit$courierNote.';
        icon = Icons.local_shipping_outlined;
        actionLabel = 'Track Order';
      } else {
        final label = _formatOrderStatus(effectiveStatus);
        title = 'Order $label — #${order.orderNumber}';
        message =
            '$itemSummary is confirmed and queued for dispatch from Coimbatore.';
        icon = Icons.receipt_long_outlined;
        actionLabel = 'View Order';
      }

      items.add(
        _CustomerNotificationItem(
          id: 'order_${order.id}_$effectiveStatus',
          title: title,
          message: message,
          timestamp: order.orderDate,
          icon: icon,
          isSuccessStyle: isDelivered,
          category: _NotificationFilter.ordersAndDelivery,
          actionLabel: actionLabel,
          targetRoute: '/my-orders/${order.id}',
        ),
      );
    }

    if (latestPassport != null && latestPassport.lotCode.trim().isNotEmpty) {
      final lotCode = latestPassport.lotCode.trim();
      final timestamp = latestPassport.harvestDate ?? DateTime.now();
      items.add(
        _CustomerNotificationItem(
          id: 'passport_$lotCode',
          title: 'Batch Passport Verified: Lot #$lotCode',
          message:
              '${latestPassport.farmOrigin} harvest photos and mill inspection logs are live for ${latestPassport.linkedProductName ?? latestPassport.cottonVariety}.',
          timestamp: timestamp,
          icon: Icons.verified_outlined,
          isSuccessStyle: true,
          category: _NotificationFilter.ordersAndDelivery,
          actionLabel: 'View Passport',
          targetRoute: '/traceability?q=${Uri.encodeComponent(lotCode)}',
        ),
      );
    }

    if (wishlistIds.isNotEmpty && catalogProducts.isNotEmpty) {
      for (final product in catalogProducts) {
        if (!wishlistIds.contains(product.id) || !product.inStock) continue;
        final stockNote = product.stockQuantity <= 5
            ? 'Fresh loom batch available — only ${product.stockQuantity} pieces remaining.'
            : 'In stock and ready to ship from our Coimbatore partner looms.';
        items.add(
          _CustomerNotificationItem(
            id: 'wishlist_restock_${product.id}_${product.stockQuantity}',
            title: 'Wishlist Restock: ${product.name}',
            message: stockNote,
            timestamp: DateTime.now(),
            icon: Icons.inventory_2_outlined,
            isSuccessStyle: false,
            category: _NotificationFilter.wishlistAndRestocks,
            actionLabel: 'View Item',
            targetRoute: '/products/${product.slug}',
          ),
        );
      }
    }

    items.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final ordersAsync = ref.watch(customerMyOrdersProvider);
    final passportAsync = ref.watch(_latestPassportNotificationProvider);
    final broadcastsAsync = ref.watch(_storefrontBroadcastsProvider);
    final productsAsync =
        ref.watch(customerProductsProvider(const ProductFilterParams(size: 60)));
    final wishlistIds = ref.watch(wishlistProvider);

    final isLoading =
        ordersAsync.isLoading && passportAsync.isLoading && productsAsync.isLoading;

    final allItems = _buildFeed(
      orders: ordersAsync.valueOrNull ?? const [],
      latestPassport: passportAsync.valueOrNull,
      catalogProducts: productsAsync.valueOrNull ?? const [],
      wishlistIds: wishlistIds,
      broadcasts: broadcastsAsync.valueOrNull ?? const [],
    );

    final filteredItems = _filter == _NotificationFilter.all
        ? allItems
        : allItems.where((n) => n.category == _filter).toList();

    final hasUnread = allItems.any((item) => !_readIds.contains(item.id));

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 840),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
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
                          'Notifications',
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
                          'Order dispatch updates, restock alerts, and batch verification notices.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    if (allItems.isNotEmpty)
                      InkWell(
                        onTap: hasUnread ? () => _markAllAsRead(allItems) : null,
                        borderRadius: AppSpacing.roundedSm,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: 4,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.done_all,
                                size: 16,
                                color: hasUnread
                                    ? AppColors.deepCharcoal
                                    : AppColors.textTertiary,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Mark all as read',
                                style: AppTypography.labelMedium.copyWith(
                                  color: hasUnread
                                      ? AppColors.deepCharcoal
                                      : AppColors.textTertiary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // Filter Pills Row
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    _FilterTabPill(
                      label: 'All (${allItems.length})',
                      selected: _filter == _NotificationFilter.all,
                      onTap: () =>
                          setState(() => _filter = _NotificationFilter.all),
                    ),
                    _FilterTabPill(
                      label: 'Orders & Delivery',
                      selected:
                          _filter == _NotificationFilter.ordersAndDelivery,
                      onTap: () => setState(
                        () => _filter = _NotificationFilter.ordersAndDelivery,
                      ),
                    ),
                    _FilterTabPill(
                      label: 'Wishlist & Restocks',
                      selected:
                          _filter == _NotificationFilter.wishlistAndRestocks,
                      onTap: () => setState(
                        () => _filter = _NotificationFilter.wishlistAndRestocks,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1, color: AppColors.borderSubtle),
                const SizedBox(height: AppSpacing.lg),

                if (isLoading)
                  const SizedBox(
                    height: 240,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.earthBrown,
                      ),
                    ),
                  )
                else if (filteredItems.isEmpty)
                  CustomerEmptyStateCard(
                    icon: Icons.notifications_none_outlined,
                    title: _filter == _NotificationFilter.all
                        ? 'No notifications yet'
                        : 'No updates in this category',
                    description: _filter == _NotificationFilter.all
                        ? 'Order tracking updates, wishlist restock alerts, and verified batch notices will appear here.'
                        : 'Switch back to All notifications or explore our organic cotton storefront.',
                    primaryLabel: _filter == _NotificationFilter.all
                        ? 'Explore Products'
                        : 'Show All Updates',
                    onPrimaryTap: () {
                      if (_filter == _NotificationFilter.all) {
                        context.go('/products');
                      } else {
                        setState(() => _filter = _NotificationFilter.all);
                      }
                    },
                    secondaryLabel: 'Inspect Cotton Passport',
                    onSecondaryTap: () => context.go('/traceability'),
                  )
                else
                  Column(
                    children: [
                      for (var i = 0; i < filteredItems.length; i++) ...[
                        _NotificationCard(
                          item: filteredItems[i],
                          isUnread: !_readIds.contains(filteredItems[i].id),
                          formattedTime:
                              _dateFormat.format(filteredItems[i].timestamp),
                          isMobile: isMobile,
                          onTap: () => _openNotification(filteredItems[i]),
                        ),
                        if (i < filteredItems.length - 1)
                          const SizedBox(height: AppSpacing.md),
                      ],
                    ],
                  ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterTabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterTabPill({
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

class _NotificationCard extends StatelessWidget {
  final _CustomerNotificationItem item;
  final bool isUnread;
  final String formattedTime;
  final bool isMobile;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.item,
    required this.isUnread,
    required this.formattedTime,
    required this.isMobile,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final badgeBg =
        item.isSuccessStyle ? AppColors.successLight : AppColors.warmCream;
    final badgeIconColor =
        item.isSuccessStyle ? AppColors.success : AppColors.earthBrownDark;

    final actionButton = OutlinedButton(
      onPressed: onTap,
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
      child: Text(
        item.actionLabel,
        style: AppTypography.labelMedium.copyWith(
          color: AppColors.deepCharcoal,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedLg,
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeBg,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  item.icon,
                  size: 19,
                  color: badgeIconColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            item.title,
                            style: AppTypography.titleLarge.copyWith(
                              color: AppColors.deepCharcoal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.earthBrownDark,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.message,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      formattedTime,
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                    if (item.imageUrl != null &&
                        item.imageUrl!.trim().isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.sm),
                      ClipRRect(
                        borderRadius: AppSpacing.roundedMd,
                        child: item.imageUrl!.startsWith('assets/')
                            ? Image.asset(
                                item.imageUrl!,
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                              )
                            : Image.network(
                                item.imageUrl!,
                                height: 150,
                                width: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    const SizedBox.shrink(),
                              ),
                      ),
                    ],
                    if (isMobile) ...[
                      const SizedBox(height: AppSpacing.md),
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
      ),
    );
  }
}
