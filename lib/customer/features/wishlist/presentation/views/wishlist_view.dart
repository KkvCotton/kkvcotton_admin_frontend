import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_product_card.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';
import '../providers/wishlist_provider.dart';

class WishlistView extends ConsumerWidget {
  const WishlistView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wishlist = ref.watch(wishlistProvider);
    final isMobile = ResponsiveLayout.isMobile(context);
    final colCount = ResponsiveLayout.getGridColumnCount(context);

    if (wishlist.isEmpty) {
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
                    Icons.favorite_border,
                    size: 64,
                    color: AppColors.earthBrown,
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Your wishlist is empty',
                  style: AppTypography.headlineSmall.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.deepCharcoal,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Save your favorite pure cotton sarees, dhotis, and handloom textiles here.',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                ElevatedButton(
                  onPressed: () => context.go('/products'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.earthBrown,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                    ),
                  ),
                  child: const Text('Explore Catalog'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Load products to find wishlisted products
    final productsAsync = ref.watch(
      customerProductsProvider(const ProductFilterParams(size: 100)),
    );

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
                      'SAVED FAVORITES',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.earthBrown,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      'My Wishlist (${wishlist.length} items)',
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
                TextButton(
                  onPressed: () => ref.read(wishlistProvider.notifier).clear(),
                  child: const Text('Clear All', style: TextStyle(color: Colors.red)),
                ),
              ],
            ),
            const SizedBox(height: 24),

            productsAsync.when(
              data: (products) {
                final wishlistedProducts =
                    products.where((p) => wishlist.contains(p.id)).toList();

                if (wishlistedProducts.isEmpty) {
                  return Container(
                    height: 200,
                    alignment: Alignment.center,
                    child: Text(
                      '${wishlist.length} item(s) saved in wishlist.',
                      style: AppTypography.bodyMedium,
                    ),
                  );
                }

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: wishlistedProducts.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: colCount,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 0.65,
                  ),
                  itemBuilder: (context, index) {
                    return CustomerProductCard(product: wishlistedProducts[index]);
                  },
                );
              },
              loading: () => const SizedBox(
                height: 250,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.earthBrown),
                ),
              ),
              error: (err, _) => const Text('Unable to load wishlisted items.'),
            ),
          ],
        ),
      ),
    );
  }
}
