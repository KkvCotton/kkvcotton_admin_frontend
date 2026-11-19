import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';

class CustomerProductCard extends ConsumerWidget {
  final CustomerProduct product;
  final VoidCallback? onTap;

  const CustomerProductCard({
    super.key,
    required this.product,
    this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistProvider);
    final isWishlisted = wishlist.contains(product.id);

    return InkWell(
      onTap: onTap ?? () => context.push('/products/${product.slug}'),
      borderRadius: AppDimensions.borderRadiusMedium,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: AppDimensions.borderRadiusMedium,
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image & Overlay Badges
            Expanded(
              flex: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    color: AppColors.warmCream,
                    child: product.primaryImageUrl.isNotEmpty
                        ? Image.network(
                            product.primaryImageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
                          )
                        : _buildPlaceholder(),
                  ),

                  // Discount Badge
                  if (product.hasDiscount)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.earthBrown,
                          borderRadius: AppDimensions.borderRadiusSmall,
                        ),
                        child: Text(
                          '${product.discountPercentage}% OFF',
                          style: AppTypography.bodySmall.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 10,
                          ),
                        ),
                      ),
                    ),

                  // Wishlist Button
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Material(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          ref
                              .read(wishlistProvider.notifier)
                              .toggleWishlist(product.id);
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(6.0),
                          child: Icon(
                            isWishlisted
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 18,
                            color: isWishlisted ? Colors.red : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // Out of Stock Overlay
                  if (!product.inStock)
                    Container(
                      color: Colors.black.withValues(alpha: 0.4),
                      alignment: Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: AppDimensions.borderRadiusSmall,
                        ),
                        child: Text(
                          'OUT OF STOCK',
                          style: AppTypography.labelMedium.copyWith(
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Details Section
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Category pill / Fabric Composition
                        Text(
                          product.categoryName.toUpperCase(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.earthBrown,
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                          ),
                        ),
                        const SizedBox(height: 3),

                        // Title
                        Text(
                          product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleSmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),

                    // Price & Cart Trigger
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            children: [
                              Text(
                                CurrencyFormatter.format(product.price),
                                style: AppTypography.titleMedium.copyWith(
                                  color: AppColors.deepCharcoal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (product.hasDiscount)
                                Text(
                                  CurrencyFormatter.format(product.compareAtPrice),
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textTertiary,
                                    decoration: TextDecoration.lineThrough,
                                    fontSize: 11,
                                  ),
                                ),
                            ],
                          ),
                        ),

                        // Quick Add Button
                        InkWell(
                          onTap: product.inStock
                              ? () {
                                  ref.read(cartProvider.notifier).addItem(
                                        CartItem(
                                          productId: product.id,
                                          name: product.name,
                                          slug: product.slug,
                                          unitPrice: product.price,
                                          imageUrl: product.primaryImageUrl,
                                          quantity: 1,
                                          stockQuantity: product.stockQuantity,
                                          fabricInfo: product.fabricComposition,
                                        ),
                                      );
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        'Added "${product.name}" to cart',
                                        style: const TextStyle(color: Colors.white),
                                      ),
                                      backgroundColor: AppColors.deepCharcoal,
                                      duration: const Duration(seconds: 2),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              : null,
                          borderRadius: AppDimensions.borderRadiusSmall,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: product.inStock
                                  ? AppColors.warmCream
                                  : Colors.grey.shade200,
                              borderRadius: AppDimensions.borderRadiusSmall,
                              border: Border.all(
                                color: product.inStock
                                    ? AppColors.naturalBeige
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Icon(
                              Icons.add_shopping_cart,
                              size: 16,
                              color: product.inStock
                                  ? AppColors.earthBrown
                                  : AppColors.textDisabled,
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

  Widget _buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.texture,
            size: 32,
            color: AppColors.naturalBeige.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 4),
          Text(
            'KKV Cotton',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.earthBrown,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
