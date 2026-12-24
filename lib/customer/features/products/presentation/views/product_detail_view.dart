import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_auth_dialog.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import '../providers/products_provider.dart';

class ProductDetailView extends ConsumerStatefulWidget {
  final String slug;

  const ProductDetailView({super.key, required this.slug});

  @override
  ConsumerState<ProductDetailView> createState() => _ProductDetailViewState();
}

class _ProductDetailViewState extends ConsumerState<ProductDetailView> {
  int _selectedImageIndex = 0;
  int _quantity = 1;
  String? _selectedSize;
  String? _selectedColour;

  Color _resolveSwatchColor(String colourName) {
    final normalized = colourName.trim().toLowerCase();
    if (normalized.contains('ivory') ||
        normalized.contains('white') ||
        normalized.contains('unbleached') ||
        normalized.contains('cream')) {
      return AppColors.cottonWhite;
    }
    if (normalized.contains('beige') ||
        normalized.contains('sand') ||
        normalized.contains('oat') ||
        normalized.contains('ecru') ||
        normalized.contains('natural')) {
      return AppColors.naturalBeige;
    }
    if (normalized.contains('brown') ||
        normalized.contains('khadi') ||
        normalized.contains('earth') ||
        normalized.contains('bark')) {
      return AppColors.earthBrown;
    }
    if (normalized.contains('charcoal') || normalized.contains('black')) {
      return AppColors.deepCharcoal;
    }
    if (normalized.contains('green') ||
        normalized.contains('olive') ||
        normalized.contains('sage')) {
      return AppColors.successDark;
    }
    if (normalized.contains('indigo') || normalized.contains('blue')) {
      return AppColors.info;
    }
    if (normalized.contains('terracotta') || normalized.contains('rust')) {
      return AppColors.warningDark;
    }
    return AppColors.chartTrack;
  }

  void _syncDefaults(CustomerProduct product) {
    if (_selectedSize == null && product.sizes.isNotEmpty) {
      _selectedSize = product.sizes.first;
    }
    if (_selectedColour == null && product.colours.isNotEmpty) {
      _selectedColour = product.colours.first;
    }
  }

  void _addProductToCart(CustomerProduct product, {bool goToCheckout = false}) {
    final variantParts = <String>[
      if (_selectedSize != null && _selectedSize!.isNotEmpty) _selectedSize!,
      if (_selectedColour != null && _selectedColour!.isNotEmpty)
        _selectedColour!,
      product.fabricComposition,
    ];

    ref.read(cartProvider.notifier).addItem(
          CartItem(
            productId: product.id,
            name: product.name,
            slug: product.slug,
            unitPrice: product.price,
            imageUrl: product.primaryImageUrl,
            quantity: _quantity,
            stockQuantity: product.stockQuantity,
            fabricInfo: variantParts.join(' · '),
            lotCode: product.lotCode,
          ),
        );

    if (goToCheckout) {
      final auth = ref.read(customerAuthProvider);
      if (auth.isAuthenticated) {
        context.push('/checkout');
      } else {
        CustomerAuthDialog.show(context, redirectPath: '/checkout');
      }
      return;
    }

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Added $_quantity × "${product.name}" to cart'),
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
    final productAsync = ref.watch(customerProductDetailProvider(widget.slug));
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final isMobile = ResponsiveLayout.isMobile(context);
    final wishlist = ref.watch(wishlistProvider);

    return CustomerScaffold(
      body: productAsync.when(
        loading: () => const SizedBox(
          height: 450,
          child: Center(
            child: CircularProgressIndicator(color: AppColors.earthBrown),
          ),
        ),
        error: (_, _) => Container(
          height: 300,
          alignment: Alignment.center,
          child: Text(
            'Unable to load product details.',
            style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
          ),
        ),
        data: (product) {
          if (product == null) {
            return Container(
              height: 400,
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.search_off,
                    size: 48,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text('Product not found', style: AppTypography.titleLarge),
                  const SizedBox(height: AppSpacing.md),
                  ElevatedButton(
                    onPressed: () => context.go('/products'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.earthBrownDark,
                      foregroundColor: AppColors.cottonWhite,
                    ),
                    child: const Text('Back to Catalog'),
                  ),
                ],
              ),
            );
          }

          _syncDefaults(product);
          final isWishlisted = wishlist.contains(product.id);
          final catSlug = product.categorySlug ??
              product.categoryName
                  .toLowerCase()
                  .replaceAll(RegExp(r'[^a-z0-9]+'), '-');

          return ResponsiveContainer(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
              vertical: AppSpacing.lg,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Breadcrumbs Row
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    InkWell(
                      onTap: () => context.go('/'),
                      child: Text(
                        'Home',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                    InkWell(
                      onTap: () => context.go('/categories/$catSlug'),
                      child: Text(
                        product.categoryName,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right,
                      size: 14,
                      color: AppColors.textTertiary,
                    ),
                    Text(
                      product.name,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.lg),

                // 2-Column Main Split: Gallery Left + Purchase Card Right
                if (isDesktop)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 52,
                        child: _buildGallery(product, isMobile),
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(
                        flex: 48,
                        child: _buildPurchaseCard(product, isWishlisted),
                      ),
                    ],
                  )
                else ...[
                  _buildGallery(product, isMobile),
                  const SizedBox(height: AppSpacing.lg),
                  _buildPurchaseCard(product, isWishlisted),
                ],

                if (product.description.trim().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.xl),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xl),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppSpacing.roundedXl,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Craft & Material Notes',
                          style: AppTypography.headlineSmall.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          product.description,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGallery(CustomerProduct product, bool isMobile) {
    final images = product.imageUrls;
    final hasImages = images.isNotEmpty;
    final currentImage = hasImages
        ? images[_selectedImageIndex.clamp(0, images.length - 1)]
        : '';

    final mainHeight = isMobile ? 310.0 : 450.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: mainHeight,
          decoration: BoxDecoration(
            color: AppColors.warmCream,
            borderRadius: AppSpacing.roundedXl,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: currentImage.isNotEmpty
              ? Image.network(
                  currentImage,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _buildPlaceholder(),
                )
              : _buildPlaceholder(),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: AppSpacing.md),
          SizedBox(
            height: 82,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                final isSelected = _selectedImageIndex == index;
                return InkWell(
                  onTap: () => setState(() => _selectedImageIndex = index),
                  borderRadius: AppSpacing.roundedMd,
                  child: Container(
                    width: 112,
                    decoration: BoxDecoration(
                      borderRadius: AppSpacing.roundedMd,
                      border: Border.all(
                        color: isSelected
                            ? AppColors.earthBrownDark
                            : AppColors.borderSubtle,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.network(
                      images[index],
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.texture,
                        color: AppColors.earthBrown,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPurchaseCard(CustomerProduct product, bool isWishlisted) {
    final hasLot = product.lotCode != null && product.lotCode!.trim().isNotEmpty;
    final badgeLabel = hasLot
        ? 'GOTS Traceable · Lot #${product.lotCode}'
        : product.categoryName;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Badges Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 14,
                      color: AppColors.successDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      badgeLabel,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.successDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                product.inStock
                    ? 'In Stock (${product.stockQuantity} available)'
                    : 'Out of Stock',
                style: AppTypography.labelMedium.copyWith(
                  color: product.inStock ? AppColors.successDark : AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),

          // Title & SKU Spec Line
          Text(
            product.name,
            style: AppTypography.displaySmall.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'SKU: ${product.sku} · ${product.fabricComposition}',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Price Row
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: 4,
            children: [
              Text(
                CurrencyFormatter.format(product.price),
                style: AppTypography.displayMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (product.hasDiscount)
                Text(
                  CurrencyFormatter.format(product.compareAtPrice),
                  style: AppTypography.titleLarge.copyWith(
                    color: AppColors.textTertiary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              Text(
                'Inclusive of GST · Free shipping above ₹1,500',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),

          // Select Size
          if (product.sizes.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Select Size',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final size in product.sizes)
                  InkWell(
                    onTap: () => setState(() => _selectedSize = size),
                    borderRadius: AppSpacing.roundedMd,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 9,
                      ),
                      decoration: BoxDecoration(
                        color: _selectedSize == size
                            ? AppColors.warmCream
                            : AppColors.surface,
                        borderRadius: AppSpacing.roundedMd,
                        border: Border.all(
                          color: _selectedSize == size
                              ? AppColors.earthBrownDark
                              : AppColors.border,
                          width: _selectedSize == size ? 1.5 : 1,
                        ),
                      ),
                      child: Text(
                        size,
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: _selectedSize == size
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],

          // Shade Selector
          if (product.colours.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              'Shade: ${_selectedColour ?? product.colours.first}',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.sm,
              children: [
                for (final colour in product.colours)
                  Tooltip(
                    message: colour,
                    child: InkWell(
                      onTap: () => setState(() => _selectedColour = colour),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 28,
                        height: 28,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _selectedColour == colour
                                ? AppColors.earthBrownDark
                                : AppColors.borderSubtle,
                            width: _selectedColour == colour ? 2 : 1,
                          ),
                        ),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _resolveSwatchColor(colour),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],

          // Quantity & Add to Cart Row
          const SizedBox(height: AppSpacing.lg),
          if (product.inStock) ...[
            Row(
              children: [
                Container(
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove, size: 16),
                        onPressed: _quantity > 1
                            ? () => setState(() => _quantity--)
                            : null,
                        constraints:
                            const BoxConstraints(minWidth: 32, minHeight: 36),
                        padding: EdgeInsets.zero,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          '$_quantity',
                          style: AppTypography.titleLarge.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.add, size: 16),
                        onPressed: _quantity < product.stockQuantity
                            ? () => setState(() => _quantity++)
                            : null,
                        constraints:
                            const BoxConstraints(minWidth: 32, minHeight: 36),
                        padding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: SizedBox(
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () => _addProductToCart(product),
                      icon: const Icon(Icons.shopping_bag_outlined, size: 18),
                      label: Text(
                        'Add to Cart',
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.cottonWhite,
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
                ),
                const SizedBox(width: AppSpacing.sm),
                InkWell(
                  onTap: () => ref
                      .read(wishlistProvider.notifier)
                      .toggleWishlist(product.id),
                  borderRadius: AppSpacing.roundedMd,
                  child: Container(
                    width: 44,
                    height: 44,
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
                      isWishlisted ? Icons.favorite : Icons.favorite_border,
                      size: 18,
                      color: isWishlisted
                          ? AppColors.error
                          : AppColors.deepCharcoal,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            SizedBox(
              height: 42,
              child: OutlinedButton(
                onPressed: () => _addProductToCart(product, goToCheckout: true),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.deepCharcoal,
                  side: const BorderSide(color: AppColors.border),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
                child: Text(
                  'Buy Now',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ] else
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.warmCream,
                  disabledBackgroundColor: AppColors.warmCream,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
                child: Text(
                  'Currently Out of Stock',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.textDisabled,
                  ),
                ),
              ),
            ),

          // Farm-to-Loom Passport Strip
          const SizedBox(height: AppSpacing.lg),
          InkWell(
            onTap: () {
              final q = (product.lotCode != null && product.lotCode!.trim().isNotEmpty)
                  ? product.lotCode!.trim()
                  : product.sku;
              context.push('/traceability?q=${Uri.encodeComponent(q)}');
            },
            borderRadius: AppSpacing.roundedLg,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warmCream.withValues(alpha: 0.65),
                borderRadius: AppSpacing.roundedLg,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Farm-to-Loom Passport',
                          style: AppTypography.titleLarge.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          hasLot
                              ? 'Batch Lot #${product.lotCode} · Verified Handloom Co-op'
                              : 'Trace raw harvest origin, mill logs & weaver certificates',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Inspect Batch',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward,
                        size: 14,
                        color: AppColors.deepCharcoal,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // 2x2 Textile Specification Grid
          const Divider(height: AppSpacing.xl, color: AppColors.divider),
          Row(
            children: [
              Expanded(
                child: _SpecBlock(
                  label: 'Fabric Weight',
                  value: product.weightGrams != null
                      ? '${product.weightGrams!.toStringAsFixed(0)} g'
                      : '${product.threadCount ?? 80}s Combed Yarn',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _SpecBlock(
                  label: 'Composition',
                  value: product.fabricComposition,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: _SpecBlock(
                  label: 'Weave Style',
                  value: product.weaveType ?? 'Traditional Handloom',
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: _SpecBlock(
                  label: 'Quality Assurance',
                  value: '${product.averageRating} ★ (${product.reviewsCount} reviews)',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Icon(Icons.texture, size: 64, color: AppColors.naturalBeige),
    );
  }
}

class _SpecBlock extends StatelessWidget {
  final String label;
  final String value;

  const _SpecBlock({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.titleMedium.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
