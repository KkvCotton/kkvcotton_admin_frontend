import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_auth_dialog.dart';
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
          ? 'Coupon "$code" successfully applied!'
          : 'Invalid coupon code. Try "COTTON10" or "KKVWELCOME"';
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

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final isMobile = ResponsiveLayout.isMobile(context);

    if (cart.isEmpty) {
      return CustomerScaffold(
        body: ResponsiveContainer(
          padding: const EdgeInsets.symmetric(vertical: 80),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.shopping_bag_outlined,
                    size: 64,
                    color: AppColors.earthBrown,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Your shopping bag is empty',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepCharcoal,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Explore our handcrafted pure cotton sarees, traditional dhotis, and linens.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                ElevatedButton.icon(
                  onPressed: () => context.go('/products'),
                  icon: const Icon(Icons.shopping_bag),
                  label: const Text('Start Shopping'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.earthBrown,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CHECKOUT PREPARATION',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.earthBrown,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      'Shopping Bag (${cart.itemCount} items)',
                      style: (isMobile
                              ? AppTypography.headlineSmall
                              : AppTypography.headlineMedium)
                          .copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepCharcoal,
                      ),
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: () => ref.read(cartProvider.notifier).clearCart(),
                  icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                  label: const Text('Clear Bag', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (isDesktop)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left: Items (65%)
                  Expanded(
                    flex: 65,
                    child: _buildItemsList(cart),
                  ),
                  const SizedBox(width: 32),

                  // Right: Summary (35%)
                  Expanded(
                    flex: 35,
                    child: _buildSummaryCard(cart),
                  ),
                ],
              )
            else ...[
              _buildItemsList(cart),
              const SizedBox(height: 24),
              _buildSummaryCard(cart),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildItemsList(CartState cart) {
    return Column(
      children: cart.items.map((item) {
        return Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: AppDimensions.borderRadiusMedium,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Image Thumbnail
              InkWell(
                onTap: () => context.push('/products/${item.slug}'),
                child: Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: AppDimensions.borderRadiusSmall,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: item.imageUrl.isNotEmpty
                      ? Image.network(
                          item.imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Icon(Icons.texture),
                        )
                      : const Icon(Icons.texture),
                ),
              ),
              const SizedBox(width: 16),

              // Title, Fabric, Price
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkWell(
                      onTap: () => context.push('/products/${item.slug}'),
                      child: Text(
                        item.name,
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepCharcoal,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.fabricInfo,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.earthBrown,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      CurrencyFormatter.format(item.unitPrice),
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.deepCharcoal,
                      ),
                    ),
                  ],
                ),
              ),

              // Stepper & Delete
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove, size: 16),
                        onPressed: () {
                          ref
                              .read(cartProvider.notifier)
                              .updateQuantity(item.productId, item.quantity - 1);
                        },
                      ),
                      Text(
                        '${item.quantity}',
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add, size: 16),
                        onPressed: () {
                          ref
                              .read(cartProvider.notifier)
                              .updateQuantity(item.productId, item.quantity + 1);
                        },
                      ),
                    ],
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline, size: 18, color: Colors.red),
                    onPressed: () {
                      ref.read(cartProvider.notifier).removeItem(item.productId);
                    },
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildSummaryCard(CartState cart) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Summary',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 16),

          // Coupon Code Box
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _couponController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: 'Enter Coupon (COTTON10)',
                    hintStyle: AppTypography.bodySmall,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _applyCoupon,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.earthBrown,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusMedium,
                  ),
                ),
                child: const Text('Apply'),
              ),
            ],
          ),

          if (_couponMessage != null) ...[
            const SizedBox(height: 8),
            Text(
              _couponMessage!,
              style: AppTypography.bodySmall.copyWith(
                color: _couponSuccess ? AppColors.success : AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 20),
          const Divider(color: AppColors.borderSubtle),
          const SizedBox(height: 12),

          _buildSummaryRow('Subtotal', CurrencyFormatter.format(cart.subtotal)),
          if (cart.discountAmount > 0)
            _buildSummaryRow(
              'Coupon Discount (${cart.couponCode})',
              '- ${CurrencyFormatter.format(cart.discountAmount)}',
              isDiscount: true,
            ),
          _buildSummaryRow(
            'Delivery Fee',
            cart.shippingFee == 0
                ? 'FREE'
                : CurrencyFormatter.format(cart.shippingFee),
            isFree: cart.shippingFee == 0,
          ),
          _buildSummaryRow('Estimated 5% GST', CurrencyFormatter.format(cart.estimatedTax)),

          const SizedBox(height: 12),
          const Divider(color: AppColors.borderSubtle),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Total Payable',
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepCharcoal,
                ),
              ),
              Text(
                CurrencyFormatter.format(cart.total),
                style: AppTypography.displaySmall.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepCharcoal,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          // Proceed to Checkout Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _proceedToCheckout,
              icon: const Icon(Icons.lock_outline, size: 18),
              label: const Text('Proceed to Checkout'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.earthBrown,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMedium,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => context.go('/products'),
              child: const Text('Continue Shopping', style: TextStyle(color: AppColors.earthBrown)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isDiscount = false,
    bool isFree = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
          ),
          Text(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: isDiscount
                  ? AppColors.success
                  : (isFree ? AppColors.success : AppColors.deepCharcoal),
            ),
          ),
        ],
      ),
    );
  }
}
