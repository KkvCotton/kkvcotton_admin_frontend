import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_auth_dialog.dart';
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

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(customerProductDetailProvider(widget.slug));
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final isMobile = ResponsiveLayout.isMobile(context);
    final wishlist = ref.watch(wishlistProvider);

    return CustomerScaffold(
      body: productAsync.when(
        data: (product) {
          if (product == null) {
            return Container(
              height: 400,
              alignment: Alignment.center,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search_off, size: 48, color: AppColors.textTertiary),
                  const SizedBox(height: 12),
                  Text(
                    'Product not found',
                    style: AppTypography.titleMedium,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context.go('/products'),
                    style: ElevatedButton.styleFrom(backgroundColor: AppColors.earthBrown),
                    child: const Text('Back to Catalog', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            );
          }

          final isWishlisted = wishlist.contains(product.id);

          return ResponsiveContainer(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 24,
              vertical: isMobile ? 16 : 32,
            ),
            child: isDesktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Left: Gallery (55%)
                      Expanded(
                        flex: 11,
                        child: _buildGallery(product, isMobile),
                      ),
                      const SizedBox(width: 48),

                      // Right: Details & Purchase Actions (45%)
                      Expanded(
                        flex: 9,
                        child: _buildPurchasePanel(product, isWishlisted),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGallery(product, isMobile),
                      const SizedBox(height: 24),
                      _buildPurchasePanel(product, isWishlisted),
                    ],
                  ),
          );
        },
        loading: () => const SizedBox(
          height: 450,
          child: Center(
            child: CircularProgressIndicator(color: AppColors.earthBrown),
          ),
        ),
        error: (err, _) => Container(
          height: 300,
          alignment: Alignment.center,
          child: Text(
            'Unable to load product details.',
            style: AppTypography.bodyMedium.copyWith(color: Colors.red),
          ),
        ),
      ),
    );
  }

  Widget _buildGallery(CustomerProduct product, bool isMobile) {
    final images = product.imageUrls;
    final hasImages = images.isNotEmpty;
    final currentImage = hasImages
        ? images[_selectedImageIndex.clamp(0, images.length - 1)]
        : '';

    final double mainHeight = isMobile ? 320.0 : 480.0;

    return Column(
      children: [
        // Main Image Viewport
        Container(
          height: mainHeight,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColors.warmCream,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: currentImage.isNotEmpty
              ? Image.network(
                  currentImage,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
                )
              : _buildPlaceholder(),
        ),

        // Thumbnails Strip
        if (images.length > 1) ...[
          const SizedBox(height: 14),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (context, index) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final isSelected = _selectedImageIndex == index;
                return InkWell(
                  onTap: () {
                    setState(() {
                      _selectedImageIndex = index;
                    });
                  },
                  borderRadius: AppDimensions.borderRadiusSmall,
                  child: Container(
                    width: 72,
                    decoration: BoxDecoration(
                      borderRadius: AppDimensions.borderRadiusSmall,
                      border: Border.all(
                        color: isSelected ? AppColors.earthBrown : AppColors.borderSubtle,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Image.network(
                      images[index],
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.texture),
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

  Widget _buildPurchasePanel(CustomerProduct product, bool isWishlisted) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Category Pill
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.warmCream,
            borderRadius: AppDimensions.borderRadiusSmall,
          ),
          child: Text(
            product.categoryName.toUpperCase(),
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.earthBrown,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              fontSize: 11,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Title
        Text(
          product.name,
          style: AppTypography.displaySmall.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.deepCharcoal,
            height: 1.25,
          ),
        ),
        const SizedBox(height: 6),

        // SKU & Rating
        Row(
          children: [
            Text(
              'SKU: ${product.sku}',
              style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
            ),
            const SizedBox(width: 16),
            const Icon(Icons.star, size: 16, color: Colors.amber),
            const SizedBox(width: 4),
            Text(
              '${product.averageRating} (${product.reviewsCount} reviews)',
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),

        const SizedBox(height: 16),
        const Divider(color: AppColors.borderSubtle),
        const SizedBox(height: 16),

        // Price Section
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              CurrencyFormatter.format(product.price),
              style: AppTypography.displayMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (product.hasDiscount) ...[
              const SizedBox(width: 12),
              Text(
                CurrencyFormatter.format(product.compareAtPrice),
                style: AppTypography.headlineSmall.copyWith(
                  color: AppColors.textTertiary,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.earthBrown,
                  borderRadius: AppDimensions.borderRadiusSmall,
                ),
                child: Text(
                  '${product.discountPercentage}% OFF',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 4),
        Text(
          'Inclusive of all taxes (5% GST on cotton handloom textiles)',
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textTertiary,
            fontSize: 11,
          ),
        ),

        const SizedBox(height: 20),

        // Stock status
        Row(
          children: [
            Icon(
              product.inStock ? Icons.check_circle : Icons.cancel,
              size: 16,
              color: product.inStock ? AppColors.success : AppColors.error,
            ),
            const SizedBox(width: 6),
            Text(
              product.inStock
                  ? 'In Stock (${product.stockQuantity} pieces woven & ready to dispatch)'
                  : 'Currently Out of Stock',
              style: AppTypography.bodySmall.copyWith(
                color: product.inStock ? AppColors.success : AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),

        const SizedBox(height: 24),

        // Textile Attributes Strip
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.warmCream.withValues(alpha: 0.5),
            borderRadius: AppDimensions.borderRadiusMedium,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            children: [
              _buildSpecRow('Fabric Composition', product.fabricComposition),
              const Divider(color: AppColors.borderSubtle, height: 16),
              _buildSpecRow('Weave Style', product.weaveType ?? 'Traditional Handloom'),
              const Divider(color: AppColors.borderSubtle, height: 16),
              _buildSpecRow('Yarn Count', '${product.threadCount}s Combed Cotton'),
            ],
          ),
        ),

        const SizedBox(height: 28),

        // Quantity Selector
        if (product.inStock) ...[
          Row(
            children: [
              Text(
                'Quantity:',
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 16),
              Container(
                decoration: BoxDecoration(
                  borderRadius: AppDimensions.borderRadiusMedium,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 16),
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                    ),
                    Text(
                      '$_quantity',
                      style: AppTypography.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add, size: 16),
                      onPressed: _quantity < product.stockQuantity
                          ? () => setState(() => _quantity++)
                          : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 28),
        ],

        // Action Buttons
        Row(
          children: [
            // Add to Cart
            Expanded(
              flex: 3,
              child: ElevatedButton.icon(
                onPressed: product.inStock
                    ? () {
                        ref.read(cartProvider.notifier).addItem(
                              CartItem(
                                productId: product.id,
                                name: product.name,
                                slug: product.slug,
                                unitPrice: product.price,
                                imageUrl: product.primaryImageUrl,
                                quantity: _quantity,
                                stockQuantity: product.stockQuantity,
                                fabricInfo: product.fabricComposition,
                              ),
                            );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Added $_quantity x "${product.name}" to cart'),
                            backgroundColor: AppColors.deepCharcoal,
                            behavior: SnackBarBehavior.floating,
                            action: SnackBarAction(
                              label: 'View Cart',
                              textColor: AppColors.naturalBeige,
                              onPressed: () => context.push('/cart'),
                            ),
                          ),
                        );
                      }
                    : null,
                icon: const Icon(Icons.shopping_bag_outlined),
                label: const Text('Add to Cart'),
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
            const SizedBox(width: 12),

            // Buy Now
            if (product.inStock) ...[
              Expanded(
                flex: 3,
                child: ElevatedButton(
                  onPressed: () {
                    ref.read(cartProvider.notifier).addItem(
                          CartItem(
                            productId: product.id,
                            name: product.name,
                            slug: product.slug,
                            unitPrice: product.price,
                            imageUrl: product.primaryImageUrl,
                            quantity: _quantity,
                            stockQuantity: product.stockQuantity,
                            fabricInfo: product.fabricComposition,
                          ),
                        );
                    final auth = ref.read(customerAuthProvider);
                    if (auth.isAuthenticated) {
                      context.push('/checkout');
                    } else {
                      CustomerAuthDialog.show(context, redirectPath: '/checkout');
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.deepCharcoal,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                    ),
                  ),
                  child: const Text('Buy Now'),
                ),
              ),
              const SizedBox(width: 12),
            ],

            // Wishlist Heart Button
            IconButton.outlined(
              icon: Icon(
                isWishlisted ? Icons.favorite : Icons.favorite_border,
                color: isWishlisted ? Colors.red : AppColors.textPrimary,
              ),
              onPressed: () {
                ref.read(wishlistProvider.notifier).toggleWishlist(product.id);
              },
              style: IconButton.styleFrom(
                padding: const EdgeInsets.all(14),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMedium,
                ),
                side: const BorderSide(color: AppColors.border),
              ),
            ),
          ],
        ),

        const SizedBox(height: 36),

        // Description
        Text(
          'Product Description',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepCharcoal,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          product.description,
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textSecondary,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildSpecRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
        ),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepCharcoal,
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholder() {
    return const Center(
      child: Icon(Icons.texture, size: 64, color: AppColors.naturalBeige),
    );
  }
}
