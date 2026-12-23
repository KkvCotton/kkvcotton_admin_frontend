import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/addresses/presentation/providers/saved_addresses_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_auth_dialog.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import '../providers/cart_provider.dart';

class CartView extends ConsumerStatefulWidget {
  const CartView({super.key});

  @override
  ConsumerState<CartView> createState() => _CartViewState();
}

class _CartViewState extends ConsumerState<CartView> {
  final TextEditingController _couponController = TextEditingController();
  String? _couponMessage;
  bool _couponSuccess = false;

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  void _applyCoupon() {
    final code = _couponController.text.trim();
    if (code.isEmpty) return;

    final success = ref.read(cartProvider.notifier).applyCoupon(code);
    setState(() {
      _couponSuccess = success;
      _couponMessage = success
          ? 'Promo code "$code" applied!'
          : 'Invalid promo code. Try "COTTON10" or "KKVWELCOME"';
    });
  }

  void _proceedToCheckout() {
    final auth = ref.read(customerAuthProvider);
    if (auth.isAuthenticated) {
      context.push('/checkout');
    } else {
      CustomerAuthDialog.show(context, redirectPath: '/checkout');
    }
  }

  Map<String, dynamic>? _resolveDeliveryAddress(
    List<SavedAddressItem> addresses,
  ) {
    if (addresses.isEmpty) return null;
    final selected = addresses.firstWhere(
      (a) => a.isDefault,
      orElse: () => addresses.first,
    );
    return selected.toJson();
  }

  Future<void> _showQuickAddressDialog(
    Map<String, dynamic>? current,
    String? defaultName,
  ) async {
    final nameCtrl = TextEditingController(
      text: current?['name']?.toString() ??
          current?['fullName']?.toString() ??
          defaultName ??
          '',
    );
    final line1Ctrl = TextEditingController(
      text: current?['line1']?.toString() ??
          current?['addressLine1']?.toString() ??
          '',
    );
    final cityCtrl = TextEditingController(
      text: current?['city']?.toString() ?? 'Coimbatore',
    );
    final stateCtrl = TextEditingController(
      text: current?['state']?.toString() ?? 'Tamil Nadu',
    );
    final pinCtrl = TextEditingController(
      text: current?['pin']?.toString() ??
          current?['postalCode']?.toString() ??
          '',
    );

    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedLg,
        ),
        title: Text(
          'Delivery Address',
          style: AppTypography.headlineSmall.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: SingleChildScrollView(
          child: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Recipient Name'),
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: line1Ctrl,
                  decoration: const InputDecoration(labelText: 'Street Address'),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: cityCtrl,
                        decoration: const InputDecoration(labelText: 'City'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: TextField(
                        controller: pinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'PIN Code'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                TextField(
                  controller: stateCtrl,
                  decoration: const InputDecoration(labelText: 'State'),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty ||
                  line1Ctrl.text.trim().isEmpty) {
                return;
              }
              final item = SavedAddressItem(
                id: DateTime.now().millisecondsSinceEpoch,
                label: 'Home',
                recipientName: nameCtrl.text.trim(),
                phone: current?['phone']?.toString() ?? '',
                addressLine1: line1Ctrl.text.trim(),
                city: cityCtrl.text.trim(),
                state: stateCtrl.text.trim(),
                postalCode: pinCtrl.text.trim(),
                isDefault: true,
              );
              await ref.read(savedAddressesProvider.notifier).addOrUpdate(item);
              if (ctx.mounted) Navigator.of(ctx).pop(true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.earthBrownDark,
              foregroundColor: AppColors.cottonWhite,
            ),
            child: const Text('Save Address'),
          ),
        ],
      ),
    );

    nameCtrl.dispose();
    line1Ctrl.dispose();
    cityCtrl.dispose();
    stateCtrl.dispose();
    pinCtrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final auth = ref.watch(customerAuthProvider);
    final addresses = ref.watch(savedAddressesProvider);
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final isMobile = ResponsiveLayout.isMobile(context);

    if (cart.isEmpty) {
      return CustomerScaffold(
        body: ResponsiveContainer(
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
            vertical: AppSpacing.xxxl,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: CustomerEmptyStateCard(
                icon: Icons.shopping_bag_outlined,
                title: 'Your cotton bag is empty',
                description:
                    'Explore our breathable 300 TC percale bedding, handspun khadi apparel, and combed bath linens—each woven with a verifiable farm-to-loom passport.',
                primaryLabel: 'Start Shopping',
                onPrimaryTap: () => context.go('/products'),
                secondaryLabel: 'Browse Categories',
                onSecondaryTap: () => context.go('/categories'),
              ),
            ),
          ),
        ),
      );
    }

    final savedAddress = _resolveDeliveryAddress(addresses);
    final remainingForFreeShipping = (999.0 - cart.subtotal).clamp(0.0, 999.0);
    final shippingBannerText = cart.shippingFee == 0
        ? 'Free organic cotton shipping unlocked'
        : 'Add ${CurrencyFormatter.format(remainingForFreeShipping)} more for free shipping';

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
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
                      'Shopping Cart',
                      style: (isMobile
                              ? AppTypography.headlineLarge
                              : AppTypography.displayMedium)
                          .copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepCharcoal,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${cart.itemCount} ${cart.itemCount == 1 ? 'item' : 'items'} in your bag · $shippingBannerText',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => ref.read(cartProvider.notifier).clearCart(),
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  label: Text(
                    'Clear Bag',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            if (isDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 65,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildDeliveryAddressCard(
                          savedAddress: savedAddress,
                          customerName: auth.customerName,
                          isMobile: isMobile,
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _buildItemsList(cart, isMobile),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(
                    flex: 35,
                    child: _buildSummaryCard(cart),
                  ),
                ],
              )
            else ...[
              _buildDeliveryAddressCard(
                savedAddress: savedAddress,
                customerName: auth.customerName,
                isMobile: isMobile,
              ),
              const SizedBox(height: AppSpacing.md),
              _buildItemsList(cart, isMobile),
              const SizedBox(height: AppSpacing.lg),
              _buildSummaryCard(cart),
            ],
            const SizedBox(height: AppSpacing.xl),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryAddressCard({
    required Map<String, dynamic>? savedAddress,
    required String? customerName,
    required bool isMobile,
  }) {
    final recipient = savedAddress?['name']?.toString() ??
        savedAddress?['fullName']?.toString() ??
        (customerName != null && customerName.trim().isNotEmpty
            ? customerName.trim()
            : 'Guest Customer');
    final isDefault = savedAddress?['isDefault'] == true;

    final addressParts = <String>[
      if (savedAddress?['line1'] != null &&
          savedAddress!['line1'].toString().trim().isNotEmpty)
        savedAddress['line1'].toString().trim(),
      if (savedAddress?['addressLine1'] != null &&
          savedAddress!['addressLine1'].toString().trim().isNotEmpty)
        savedAddress['addressLine1'].toString().trim(),
      if (savedAddress?['city'] != null &&
          savedAddress!['city'].toString().trim().isNotEmpty)
        savedAddress['city'].toString().trim(),
      if (savedAddress?['state'] != null &&
          savedAddress!['state'].toString().trim().isNotEmpty)
        savedAddress['state'].toString().trim(),
      if (savedAddress?['pin'] != null &&
          savedAddress!['pin'].toString().trim().isNotEmpty)
        savedAddress['pin'].toString().trim(),
      if (savedAddress?['postalCode'] != null &&
          savedAddress!['postalCode'].toString().trim().isNotEmpty)
        savedAddress['postalCode'].toString().trim(),
    ];

    final addressLine = addressParts.isNotEmpty
        ? addressParts.join(', ')
        : 'Add or select your delivery address for Coimbatore loom dispatch.';

    final changeButton = OutlinedButton(
      onPressed: () => _showQuickAddressDialog(savedAddress, customerName),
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
        savedAddress != null ? 'Change' : 'Add Address',
        style: AppTypography.labelMedium.copyWith(
          color: AppColors.deepCharcoal,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.45),
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(
            Icons.location_on_outlined,
            size: 18,
            color: AppColors.earthBrownDark,
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  children: [
                    Text(
                      'Deliver to: $recipient',
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (isDefault)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Text(
                          'Default',
                          style: AppTypography.captionSmall.copyWith(
                            color: AppColors.earthBrownDark,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  addressLine,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (isMobile) ...[
                  const SizedBox(height: AppSpacing.sm),
                  changeButton,
                ],
              ],
            ),
          ),
          if (!isMobile) ...[
            const SizedBox(width: AppSpacing.md),
            changeButton,
          ],
        ],
      ),
    );
  }

  Widget _buildItemsList(CartState cart, bool isMobile) {
    return Column(
      children: [
        for (var i = 0; i < cart.items.length; i++) ...[
          _CartItemCard(
            item: cart.items[i],
            isMobile: isMobile,
            onOpenProduct: () =>
                context.push('/products/${cart.items[i].slug}'),
            onDecrement: () => ref
                .read(cartProvider.notifier)
                .updateQuantity(cart.items[i].productId, cart.items[i].quantity - 1),
            onIncrement: () => ref
                .read(cartProvider.notifier)
                .updateQuantity(cart.items[i].productId, cart.items[i].quantity + 1),
            onRemove: () => ref
                .read(cartProvider.notifier)
                .removeItem(cart.items[i].productId),
          ),
          if (i < cart.items.length - 1) const SizedBox(height: AppSpacing.md),
        ],
      ],
    );
  }

  Widget _buildSummaryCard(CartState cart) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Order Summary',
            style: AppTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Promo Code Box
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: TextField(
                    controller: _couponController,
                    textCapitalization: TextCapitalization.characters,
                    onSubmitted: (_) => _applyCoupon(),
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w500,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Promo code (e.g. COTTON10)',
                      hintStyle: AppTypography.bodySmall.copyWith(
                        color: AppColors.textTertiary,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm + 2,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SizedBox(
                height: 40,
                child: OutlinedButton(
                  onPressed: _applyCoupon,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.deepCharcoal,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.roundedMd,
                    ),
                  ),
                  child: Text(
                    'Apply',
                    style: AppTypography.labelMedium.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),

          if (_couponMessage != null) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              _couponMessage!,
              style: AppTypography.captionSmall.copyWith(
                color: _couponSuccess ? AppColors.success : AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppSpacing.md),

          _buildSummaryRow(
            'Subtotal (${cart.itemCount} ${cart.itemCount == 1 ? 'item' : 'items'})',
            CurrencyFormatter.format(cart.subtotal),
          ),
          if (cart.discountAmount > 0)
            _buildSummaryRow(
              'Promo Discount (${cart.couponCode})',
              '- ${CurrencyFormatter.format(cart.discountAmount)}',
              isPositiveAccent: true,
            ),
          _buildSummaryRow(
            'Shipping',
            cart.shippingFee == 0
                ? 'Free'
                : CurrencyFormatter.format(cart.shippingFee),
            isPositiveAccent: cart.shippingFee == 0,
          ),
          _buildSummaryRow(
            'Estimated GST (5%)',
            CurrencyFormatter.format(cart.estimatedTax),
          ),

          const SizedBox(height: AppSpacing.xs),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppSpacing.md),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                'Total Payable',
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),
              Text(
                CurrencyFormatter.format(cart.total),
                style: AppTypography.headlineMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepCharcoal,
                ),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.lg),

          SizedBox(
            height: 46,
            child: ElevatedButton.icon(
              onPressed: _proceedToCheckout,
              icon: const Icon(
                Icons.lock_outline,
                size: 16,
                color: AppColors.cottonWhite,
              ),
              label: Text(
                'Pay ${CurrencyFormatter.format(cart.total)} via Razorpay',
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.cottonWhite,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.earthBrownDark,
                foregroundColor: AppColors.cottonWhite,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.roundedMd,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'UPI, Cards & NetBanking supported · 15-day easy returns',
            textAlign: TextAlign.center,
            style: AppTypography.captionSmall.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isPositiveAccent = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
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
              fontWeight: FontWeight.w600,
              color: isPositiveAccent
                  ? AppColors.success
                  : AppColors.deepCharcoal,
            ),
          ),
        ],
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final CartItem item;
  final bool isMobile;
  final VoidCallback onOpenProduct;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;

  const _CartItemCard({
    required this.item,
    required this.isMobile,
    required this.onOpenProduct,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final hasLot = item.lotCode != null && item.lotCode!.trim().isNotEmpty;
    final badgeLabel = hasLot
        ? 'Lot #${item.lotCode!.trim()} · GOTS Verified'
        : 'KKV Cotton · Pure Organic';

    final stepper = Container(
      height: 34,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onDecrement,
            borderRadius: AppSpacing.roundedSm,
            child: const SizedBox(
              width: 30,
              height: 34,
              child: Icon(
                Icons.remove,
                size: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              '${item.quantity}',
              style: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepCharcoal,
              ),
            ),
          ),
          InkWell(
            onTap: onIncrement,
            borderRadius: AppSpacing.roundedSm,
            child: const SizedBox(
              width: 30,
              height: 34,
              child: Icon(
                Icons.add,
                size: 14,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );

    final priceWidget = Text(
      CurrencyFormatter.format(item.totalPrice),
      style: AppTypography.titleLarge.copyWith(
        fontWeight: FontWeight.w700,
        color: AppColors.deepCharcoal,
      ),
    );

    final deleteButton = IconButton(
      onPressed: onRemove,
      tooltip: 'Remove item',
      icon: const Icon(
        Icons.delete_outline,
        size: 18,
        color: AppColors.textTertiary,
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          InkWell(
            onTap: onOpenProduct,
            borderRadius: AppSpacing.roundedMd,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: AppSpacing.roundedMd,
              ),
              clipBehavior: Clip.antiAlias,
              child: item.imageUrl.isNotEmpty
                  ? Image.network(
                      AppConfig.resolveMediaUrl(item.imageUrl),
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
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  badgeLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.captionSmall.copyWith(
                    color: hasLot ? AppColors.success : AppColors.earthBrown,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                InkWell(
                  onTap: onOpenProduct,
                  child: Text(
                    item.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  item.fabricInfo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (isMobile) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      stepper,
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          priceWidget,
                          deleteButton,
                        ],
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!isMobile) ...[
            const SizedBox(width: AppSpacing.md),
            stepper,
            const SizedBox(width: AppSpacing.lg),
            priceWidget,
            const SizedBox(width: AppSpacing.xs),
            deleteButton,
          ],
        ],
      ),
    );
  }
}
