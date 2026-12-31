import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class CustomerProductCard extends ConsumerWidget {
  final CustomerProduct product;
  final VoidCallback? onTap;
  final bool catalogStyle;

  const CustomerProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.catalogStyle = false,
  });

  String _formatSpecSubtitle() {
    if (catalogStyle) {
      final shortCat = product.categoryName.split('&').first.trim().toUpperCase();
      final weave = product.weaveType?.trim();
      final specParts = <String>[];
      if (product.weightGrams != null && product.weightGrams! >= 200) {
        specParts.add('${product.weightGrams!.round()} GSM');
      } else if (product.threadCount != null && product.threadCount! > 0) {
        specParts.add('${product.threadCount} TC');
      }
      if (weave != null &&
          weave.isNotEmpty &&
          weave.toLowerCase() != 'traditional handloom weave') {
        specParts.add(weave.toUpperCase());
      }
      final detail = specParts.join(' ');
      return detail.isNotEmpty ? '$shortCat · $detail' : shortCat;
    }

    final weave = product.weaveType?.trim();
    if (weave != null && weave.isNotEmpty) {
      return weave;
    }
    return product.fabricComposition;
  }

  void _addToBag(BuildContext context, WidgetRef ref) {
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
            lotCode: product.lotCode,
          ),
        );
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Added "${product.name}" to bag',
            style: AppTypography.bodySmall.copyWith(color: AppColors.cottonWhite),
          ),
          backgroundColor: AppColors.deepCharcoal,
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistProvider);
    final isWishlisted = wishlist.contains(product.id);
    final hasLot = product.lotCode != null && product.lotCode!.trim().isNotEmpty;

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedLg,
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap ?? () => context.push('/products/${product.slug}'),
        borderRadius: AppSpacing.roundedLg,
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
                            errorBuilder: (context, error, stackTrace) =>
                                _buildPlaceholder(),
                          )
                        : _buildPlaceholder(),
                  ),
                  if (hasLot)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: catalogStyle
                              ? AppColors.surface.withValues(alpha: 0.94)
                              : AppColors.successLight.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          catalogStyle
                              ? product.lotCode!.trim().toUpperCase()
                              : 'Lot #${product.lotCode}',
                          style: AppTypography.labelSmall.copyWith(
                            color: catalogStyle
                                ? AppColors.deepCharcoal
                                : AppColors.successDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  else if (product.hasDiscount)
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${product.discountPercentage}% OFF',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.earthBrownDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  if (catalogStyle)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Material(
                        color: AppColors.surface.withValues(alpha: 0.94),
                        shape: CircleBorder(
                          side: BorderSide(
                            color: isWishlisted
                                ? AppColors.errorBorder
                                : AppColors.borderSubtle,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => ref
                              .read(wishlistProvider.notifier)
                              .toggleWishlist(product.id),
                          child: SizedBox(
                            width: 34,
                            height: 34,
                            child: Icon(
                              isWishlisted
                                  ? Icons.favorite
                                  : Icons.favorite_border,
                              size: 16,
                              color: isWishlisted
                                  ? AppColors.error
                                  : AppColors.deepCharcoal,
                            ),
                          ),
                        ),
                      ),
                    ),
                  if (!product.inStock)
                    Container(
                      color: AppColors.deepCharcoal.withValues(alpha: 0.45),
                      alignment: Alignment.center,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.deepCharcoal,
                          borderRadius: AppSpacing.roundedSm,
                        ),
                        child: Text(
                          'OUT OF STOCK',
                          style: AppTypography.labelMedium.copyWith(
                            color: AppColors.cottonWhite,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 48,
              child: LayoutBuilder(
                builder: (context, cardConstraints) {
                  final compact = cardConstraints.maxWidth < 210;
                  return Padding(
                    padding: EdgeInsets.all(compact ? 10 : AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        if (catalogStyle) ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatSpecSubtitle(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.earthBrown,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.5,
                                  fontSize: compact ? 10 : null,
                                ),
                              ),
                              SizedBox(height: compact ? 2 : 4),
                              Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    (compact
                                            ? AppTypography.titleSmall
                                            : AppTypography.titleLarge)
                                        .copyWith(
                                          color: AppColors.deepCharcoal,
                                          fontWeight: FontWeight.w700,
                                        ),
                              ),
                              SizedBox(height: compact ? 2 : 4),
                              Text(
                                (product.shortDescription != null &&
                                        product.shortDescription!
                                            .trim()
                                            .isNotEmpty)
                                    ? product.shortDescription!.trim()
                                    : product.description,
                                maxLines: compact ? 1 : 2,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                  height: 1.35,
                                  fontSize: compact ? 11.5 : null,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      CurrencyFormatter.format(product.price),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          (compact
                                                  ? AppTypography.titleMedium
                                                  : AppTypography.titleLarge)
                                              .copyWith(
                                                color: AppColors.deepCharcoal,
                                                fontWeight: FontWeight.w700,
                                              ),
                                    ),
                                    if (product.hasDiscount)
                                      Text(
                                        CurrencyFormatter.format(
                                          product.compareAtPrice,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: AppTypography.captionSmall
                                            .copyWith(
                                              color: AppColors.textTertiary,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              SizedBox(width: compact ? 4 : AppSpacing.sm),
                              SizedBox(
                                height: compact ? 30 : 34,
                                child: ElevatedButton.icon(
                                  onPressed: product.inStock
                                      ? () => _addToBag(context, ref)
                                      : null,
                                  icon: Icon(
                                    Icons.shopping_bag_outlined,
                                    size: compact ? 13 : 14,
                                    color: product.inStock
                                        ? AppColors.cottonWhite
                                        : AppColors.textDisabled,
                                  ),
                                  label: Text(
                                    product.inStock
                                        ? (compact ? 'Add' : 'Add to Bag')
                                        : 'Out',
                                    style: AppTypography.labelSmall.copyWith(
                                      color: product.inStock
                                          ? AppColors.cottonWhite
                                          : AppColors.textDisabled,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.earthBrownDark,
                                    foregroundColor: AppColors.cottonWhite,
                                    disabledBackgroundColor: AppColors.warmCream,
                                    disabledForegroundColor:
                                        AppColors.textDisabled,
                                    elevation: 0,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: compact ? 8 : AppSpacing.md,
                                    ),
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: AppSpacing.roundedMd,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ] else ...[
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _formatSpecSubtitle(),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.textTertiary,
                                  fontSize: compact ? 11 : null,
                                ),
                              ),
                              SizedBox(height: compact ? 2 : 3),
                              Text(
                                product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    (compact
                                            ? AppTypography.titleSmall
                                            : AppTypography.titleLarge)
                                        .copyWith(
                                          color: AppColors.deepCharcoal,
                                          fontWeight: FontWeight.w700,
                                        ),
                              ),
                              SizedBox(height: compact ? 2 : 4),
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      CurrencyFormatter.format(product.price),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          (compact
                                                  ? AppTypography.titleMedium
                                                  : AppTypography.titleLarge)
                                              .copyWith(
                                                color: AppColors.deepCharcoal,
                                                fontWeight: FontWeight.w700,
                                              ),
                                    ),
                                  ),
                                  if (product.hasDiscount) ...[
                                    const SizedBox(width: AppSpacing.xs),
                                    Text(
                                      CurrencyFormatter.format(
                                        product.compareAtPrice,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.textTertiary,
                                        decoration: TextDecoration.lineThrough,
                                        fontSize: compact ? 11 : null,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              Expanded(
                                child: SizedBox(
                                  height: compact ? 32 : 36,
                                  child: ElevatedButton(
                                    onPressed: product.inStock
                                        ? () => _addToBag(context, ref)
                                        : null,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.earthBrownDark,
                                      foregroundColor: AppColors.cottonWhite,
                                      disabledBackgroundColor:
                                          AppColors.warmCream,
                                      disabledForegroundColor:
                                          AppColors.textDisabled,
                                      elevation: 0,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: compact
                                            ? AppSpacing.xs
                                            : AppSpacing.sm,
                                      ),
                                      shape: const RoundedRectangleBorder(
                                        borderRadius: AppSpacing.roundedMd,
                                      ),
                                    ),
                                    child: Text(
                                      product.inStock
                                          ? 'Add to Cart'
                                          : 'Unavailable',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTypography.labelMedium.copyWith(
                                        color: product.inStock
                                            ? AppColors.cottonWhite
                                            : AppColors.textDisabled,
                                        fontWeight: FontWeight.w600,
                                        fontSize: compact ? 12 : null,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          SizedBox(width: compact ? 6 : AppSpacing.sm),
                          InkWell(
                            onTap: () => ref
                                .read(wishlistProvider.notifier)
                                .toggleWishlist(product.id),
                            borderRadius: AppSpacing.roundedMd,
                            child: Container(
                              width: compact ? 32 : 36,
                              height: compact ? 32 : 36,
                              decoration: BoxDecoration(
                                color: AppColors.surface,
                                borderRadius: AppSpacing.roundedMd,
                                border: Border.all(
                                  color: isWishlisted
                                      ? AppColors.errorBorder
                                      : AppColors.border,
                                ),
                              ),
                              child: Icon(
                                isWishlisted
                                    ? Icons.favorite
                                    : Icons.favorite_border,
                                size: compact ? 15 : 16,
                                color: isWishlisted
                                    ? AppColors.error
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                  );
                },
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
            color: AppColors.naturalBeige.withValues(alpha: 0.8),
          ),
          const SizedBox(height: 4),
          Text(
            'KKV Cotton',
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.earthBrown,
            ),
          ),
        ],
      ),
    );
  }
}
