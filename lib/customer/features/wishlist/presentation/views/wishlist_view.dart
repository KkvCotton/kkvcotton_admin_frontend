import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_account_shell.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

import '../providers/wishlist_provider.dart';

class WishlistView extends ConsumerWidget {
  const WishlistView({super.key});

  void _moveItemToCart(
    BuildContext context,
    WidgetRef ref,
    CustomerProduct product,
  ) {
    if (!product.inStock) return;
    ref
        .read(cartProvider.notifier)
        .addItem(
          CartItem(
            productId: product.id,
            name: product.name,
            slug: product.slug,
            unitPrice: product.price,
            imageUrl: product.primaryImageUrl,
            quantity: 1,
            stockQuantity: product.stockQuantity,
            fabricInfo: product.fabricComposition,
            lotCode: product.lotCode,
          ),
        );
    ref.read(wishlistProvider.notifier).remove(product.id);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Moved "${product.name}" to cart'),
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

  void _moveAllToCart(
    BuildContext context,
    WidgetRef ref,
    List<CustomerProduct> products,
  ) {
    final inStockItems = products.where((p) => p.inStock).toList();
    if (inStockItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No in-stock wishlist items are currently available to move.',
          ),
          backgroundColor: AppColors.warningDark,
        ),
      );
      return;
    }

    final cartNotifier = ref.read(cartProvider.notifier);
    final wishlistNotifier = ref.read(wishlistProvider.notifier);
    for (final p in inStockItems) {
      cartNotifier.addItem(
        CartItem(
          productId: p.id,
          name: p.name,
          slug: p.slug,
          unitPrice: p.price,
          imageUrl: p.primaryImageUrl,
          quantity: 1,
          stockQuantity: p.stockQuantity,
          fabricInfo: p.fabricComposition,
          lotCode: p.lotCode,
        ),
      );
      wishlistNotifier.remove(p.id);
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Moved ${inStockItems.length} item(s) to your cart'),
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
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistProvider);
    final isMobile = ResponsiveLayout.isMobile(context);

    if (wishlist.isEmpty) {
      return CustomerAccountShell(
        activeSection: CustomerAccountSection.wishlist,
        child: CustomerEmptyStateCard(
          icon: Icons.favorite_border,
          title: 'Nothing saved to your wishlist yet',
          description:
              'Tap the heart icon on any cotton weave to bookmark pieces for later and receive restock alerts when fresh harvest batches arrive.',
          primaryLabel: 'Explore Catalog',
          onPrimaryTap: () => context.go('/products'),
          secondaryLabel: 'Browse Categories',
          onSecondaryTap: () => context.go('/categories'),
        ),
      );
    }

    final productsAsync = ref.watch(
      customerProductsProvider(const ProductFilterParams(size: 100)),
    );
    final screenWidth = MediaQuery.of(context).size.width;
    final colCount = screenWidth >= 1160 ? 3 : (screenWidth >= 640 ? 2 : 1);

    return CustomerAccountShell(
      activeSection: CustomerAccountSection.wishlist,
      child: productsAsync.when(
        loading: () => const SizedBox(
          height: 280,
          child: Center(
            child: CircularProgressIndicator(color: AppColors.earthBrown),
          ),
        ),
        error: (_, _) => Center(
          child: Text(
            'Unable to load wishlisted items.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
          ),
        ),
        data: (products) {
          final wishlistedProducts = products
              .where((p) => wishlist.contains(p.id))
              .toList();

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.md,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Wishlist',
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
                        '${wishlistedProducts.length} saved cotton pieces · Price and lot availability updated live',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: wishlistedProducts.isEmpty
                        ? null
                        : () => _moveAllToCart(
                            context,
                            ref,
                            wishlistedProducts,
                          ),
                    icon: const Icon(Icons.shopping_bag_outlined, size: 16),
                    label: Text(
                      'Move All to Cart',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.cottonWhite,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.earthBrownDark,
                      foregroundColor: AppColors.cottonWhite,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                        vertical: 14,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),
              if (wishlistedProducts.isEmpty)
                Container(
                  height: 200,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppSpacing.roundedLg,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Text(
                    '${wishlist.length} item(s) saved in wishlist.',
                    style: AppTypography.bodyMedium,
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: wishlistedProducts.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: colCount,
                    crossAxisSpacing: AppSpacing.lg,
                    mainAxisSpacing: AppSpacing.lg,
                    childAspectRatio: colCount == 1 ? 0.90 : 0.74,
                  ),
                  itemBuilder: (context, index) {
                    final product = wishlistedProducts[index];
                    return _WishlistItemCard(
                      product: product,
                      onOpenProduct: () =>
                          context.push('/products/${product.slug}'),
                      onMoveToCart: () =>
                          _moveItemToCart(context, ref, product),
                      onRemove: () => ref
                          .read(wishlistProvider.notifier)
                          .remove(product.id),
                    );
                  },
                ),
              const SizedBox(height: AppSpacing.xl),
            ],
          );
        },
      ),
    );
  }
}

class _WishlistItemCard extends StatelessWidget {
  final CustomerProduct product;
  final VoidCallback onOpenProduct;
  final VoidCallback onMoveToCart;
  final VoidCallback onRemove;

  const _WishlistItemCard({
    required this.product,
    required this.onOpenProduct,
    required this.onMoveToCart,
    required this.onRemove,
  });

  String _variantSpecLine() {
    final parts = <String>[];
    if (product.sizes.isNotEmpty) {
      parts.add(product.sizes.first);
    }
    if (product.colours.isNotEmpty) {
      parts.add(product.colours.first);
    }
    if (parts.isEmpty) {
      return product.weaveType ?? product.fabricComposition;
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final lotSuffix = (product.lotCode != null && product.lotCode!.isNotEmpty)
        ? ' · Lot #${product.lotCode}'
        : '';

    late final String statusText;
    late final Color statusBg;
    late final Color statusFg;

    if (!product.inStock) {
      statusText = 'Out of Stock$lotSuffix';
      statusBg = AppColors.errorLight;
      statusFg = AppColors.error;
    } else if (product.stockQuantity <= 5) {
      statusText = 'Only ${product.stockQuantity} left$lotSuffix';
      statusBg = AppColors.warningLight;
      statusFg = AppColors.warningDark;
    } else {
      statusText = 'In Stock$lotSuffix';
      statusBg = AppColors.successLight;
      statusFg = AppColors.successDark;
    }

    return InkWell(
      onTap: onOpenProduct,
      borderRadius: AppSpacing.roundedLg,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppSpacing.roundedLg,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 52,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppColors.warmCream,
                    child: product.primaryImageUrl.isNotEmpty
                        ? Image.network(
                            product.primaryImageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Center(
                              child: Icon(
                                Icons.texture,
                                size: 36,
                                color: AppColors.earthBrown,
                              ),
                            ),
                          )
                        : const Center(
                            child: Icon(
                              Icons.texture,
                              size: 36,
                              color: AppColors.earthBrown,
                            ),
                          ),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Material(
                      color: AppColors.surface.withValues(alpha: 0.94),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: onRemove,
                        child: const Padding(
                          padding: EdgeInsets.all(7),
                          child: Icon(
                            Icons.favorite,
                            size: 16,
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 48,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            statusText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              color: statusFg,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.headlineSmall.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _variantSpecLine(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          CurrencyFormatter.format(product.price),
                          style: AppTypography.titleLarge.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 36,
                            child: ElevatedButton(
                              onPressed: product.inStock ? onMoveToCart : null,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.earthBrownDark,
                                foregroundColor: AppColors.cottonWhite,
                                disabledBackgroundColor: AppColors.warmCream,
                                elevation: 0,
                                shape: const RoundedRectangleBorder(
                                  borderRadius: AppSpacing.roundedMd,
                                ),
                              ),
                              child: Text(
                                product.inStock
                                    ? 'Move to Cart'
                                    : 'Unavailable',
                                style: AppTypography.labelMedium.copyWith(
                                  color: product.inStock
                                      ? AppColors.cottonWhite
                                      : AppColors.textDisabled,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SizedBox(
                          height: 36,
                          child: OutlinedButton(
                            onPressed: onRemove,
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
                              'Remove',
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.deepCharcoal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
