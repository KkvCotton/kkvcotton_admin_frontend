import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_product_card.dart';
import '../providers/home_provider.dart';

class CustomerHomeView extends ConsumerStatefulWidget {
  const CustomerHomeView({super.key});

  @override
  ConsumerState<CustomerHomeView> createState() => _CustomerHomeViewState();
}

class _CustomerHomeViewState extends ConsumerState<CustomerHomeView> {
  final PageController _bannerController = PageController();
  int _currentBannerIndex = 0;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    _startBannerTimer();
  }

  void _startBannerTimer() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_bannerController.hasClients) {
        final next = _currentBannerIndex + 1;
        _bannerController.animateToPage(
          next,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bannersAsync = ref.watch(activeBannersProvider);
    final categoriesAsync = ref.watch(categoryTreeProvider);
    final featuredAsync = ref.watch(featuredProductsProvider);
    final newArrivalsAsync = ref.watch(newArrivalsProvider);

    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Hero Banner Carousel
          _buildHeroBanner(bannersAsync, isMobile),

          const SizedBox(height: 32),

          // 2. Trust Badges Strip
          _buildTrustBadges(isMobile),

          const SizedBox(height: 36),

          // 3. Featured Categories
          _buildCategorySection(categoriesAsync, isMobile),

          const SizedBox(height: 48),

          // 4. Featured Pure Cotton Sarees & Collections
          _buildFeaturedSection(featuredAsync, isMobile),

          const SizedBox(height: 48),

          // 5. Promotional Heritage Cotton Banner
          _buildHeritagePromo(isMobile),

          const SizedBox(height: 48),

          // 6. New Arrivals
          _buildNewArrivalsSection(newArrivalsAsync, isMobile),

          const SizedBox(height: 64),
        ],
      ),
    );
  }

  Widget _buildHeroBanner(
    AsyncValue<List<CustomerBanner>> bannersAsync,
    bool isMobile,
  ) {
    final double bannerHeight = isMobile ? 220.0 : 420.0;

    return bannersAsync.when(
      data: (banners) {
        if (banners.isEmpty) {
          return _buildDefaultHero(bannerHeight, isMobile);
        }

        return SizedBox(
          height: bannerHeight,
          child: Stack(
            children: [
              PageView.builder(
                controller: _bannerController,
                itemCount: banners.length * 1000, // Infinite loop illusion
                onPageChanged: (idx) {
                  setState(() {
                    _currentBannerIndex = idx;
                  });
                },
                itemBuilder: (context, idx) {
                  final banner = banners[idx % banners.length];
                  return InkWell(
                    onTap: () {
                      if (banner.targetUrl != null && banner.targetUrl!.isNotEmpty) {
                        context.push(banner.targetUrl!);
                      } else {
                        context.push('/products');
                      }
                    },
                    child: Container(
                      color: AppColors.warmCream,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (banner.imageUrl.isNotEmpty)
                            Image.network(
                              (isMobile &&
                                      banner.mobileImageUrl != null &&
                                      !banner.mobileImageUrl!
                                          .contains('/uploads/'))
                                  ? banner.mobileImageUrl!
                                  : banner.imageUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  _buildDefaultHero(bannerHeight, isMobile),
                            )
                          else
                            _buildDefaultHero(bannerHeight, isMobile),
                          // Subtle Gradient overlay for readable typography
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.black.withValues(alpha: 0.55),
                                  Colors.transparent,
                                ],
                                begin: Alignment.bottomCenter,
                                end: Alignment.topCenter,
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: isMobile ? 24 : 48,
                            left: isMobile ? 20 : 48,
                            right: isMobile ? 20 : 48,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  banner.title,
                                  style: (isMobile
                                          ? AppTypography.headlineMedium
                                          : AppTypography.displayMedium)
                                      .copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (banner.subtitle != null &&
                                    banner.subtitle!.isNotEmpty) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    banner.subtitle!,
                                    style: (isMobile
                                            ? AppTypography.bodySmall
                                            : AppTypography.bodyLarge)
                                        .copyWith(
                                      color: AppColors.warmCream,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                ElevatedButton(
                                  onPressed: () => context.push('/products'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.earthBrown,
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isMobile ? 18 : 28,
                                      vertical: isMobile ? 10 : 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius:
                                          AppDimensions.borderRadiusMedium,
                                    ),
                                  ),
                                  child: const Text('Explore Collection'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              // Pagination Dots
              Positioned(
                bottom: 12,
                right: 24,
                child: Row(
                  children: List.generate(
                    banners.length,
                    (index) {
                      final isSelected =
                          (_currentBannerIndex % banners.length) == index;
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        width: isSelected ? 20 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: isSelected ? Colors.white : Colors.white54,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        );
      },
      loading: () => Container(
        height: bannerHeight,
        color: AppColors.warmCream,
        child: const Center(
          child: CircularProgressIndicator(color: AppColors.earthBrown),
        ),
      ),
      error: (context, index) => _buildDefaultHero(bannerHeight, isMobile),
    );
  }

  Widget _buildDefaultHero(double height, bool isMobile) {
    return Container(
      height: height,
      color: AppColors.warmCream,
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 20 : 64,
        vertical: isMobile ? 24 : 48,
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.naturalBeige.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.spa, size: 36, color: AppColors.earthBrown),
            ),
            const SizedBox(height: 12),
            Text(
              'KKV COTTON WEAVERS',
              style: (isMobile
                      ? AppTypography.headlineSmall
                      : AppTypography.displayMedium)
                  .copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.deepCharcoal,
                letterSpacing: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              '100% Pure Organic Cotton Sarees & Traditional Dhotis',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.earthBrown,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () => context.push('/products'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.earthBrown,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMedium,
                ),
              ),
              child: const Text('Shop Storefront'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustBadges(bool isMobile) {
    final badges = [
      {'icon': Icons.verified, 'title': '100% Pure Cotton', 'sub': 'Natural breathable yarns'},
      {'icon': Icons.handshake, 'title': 'Master Handloom', 'sub': 'Directly from artisans'},
      {'icon': Icons.local_shipping, 'title': 'Free Shipping', 'sub': 'On orders above ₹999'},
      {'icon': Icons.lock_outline, 'title': 'Razorpay Secure', 'sub': 'Encrypted checkout'},
    ];

    return ResponsiveContainer(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        decoration: BoxDecoration(
          color: AppColors.warmCream.withValues(alpha: 0.6),
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            if (width < 540) {
              // Narrow mobile: vertical stacked list
              return Column(
                children: badges
                    .map((b) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6.0),
                          child: _buildBadgeItem(
                            b['icon'] as IconData,
                            b['title'] as String,
                            b['sub'] as String,
                          ),
                        ))
                    .toList(),
              );
            } else if (width < 960) {
              // Medium / tablet screens: 2x2 grid
              return Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _buildBadgeItem(
                          badges[0]['icon'] as IconData,
                          badges[0]['title'] as String,
                          badges[0]['sub'] as String,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildBadgeItem(
                          badges[1]['icon'] as IconData,
                          badges[1]['title'] as String,
                          badges[1]['sub'] as String,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildBadgeItem(
                          badges[2]['icon'] as IconData,
                          badges[2]['title'] as String,
                          badges[2]['sub'] as String,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _buildBadgeItem(
                          badges[3]['icon'] as IconData,
                          badges[3]['title'] as String,
                          badges[3]['sub'] as String,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            } else {
              // Wide desktop screens: single 4-item row
              return Row(
                children: badges
                    .map((b) => Expanded(
                          child: _buildBadgeItem(
                            b['icon'] as IconData,
                            b['title'] as String,
                            b['sub'] as String,
                          ),
                        ))
                    .toList(),
              );
            }
          },
        ),
      ),
    );
  }

  Widget _buildBadgeItem(IconData icon, String title, String subtitle) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.naturalBeige),
          ),
          child: Icon(icon, size: 20, color: AppColors.earthBrown),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCategorySection(
    AsyncValue<List<CustomerCategory>> categoriesAsync,
    bool isMobile,
  ) {
    return ResponsiveContainer(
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
                    'EXPLORE CATEGORIES',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.earthBrown,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    'Curated Handloom Weaves',
                    style: AppTypography.headlineSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => context.push('/categories'),
                child: const Text('View All', style: TextStyle(color: AppColors.earthBrown)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          categoriesAsync.when(
            data: (categories) {
              final activeCategories = categories.where((c) => c.active).toList();
              if (activeCategories.isEmpty) {
                return _buildEmptySection('No active categories found.');
              }

              return SizedBox(
                height: 120,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: activeCategories.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 16),
                  itemBuilder: (context, index) {
                    final cat = activeCategories[index];
                    return InkWell(
                      onTap: () => context.push('/categories/${cat.slug}'),
                      borderRadius: AppDimensions.borderRadiusMedium,
                      child: Container(
                        width: 100,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          borderRadius: AppDimensions.borderRadiusMedium,
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              clipBehavior: Clip.antiAlias,
                              decoration: const BoxDecoration(
                                color: AppColors.warmCream,
                                shape: BoxShape.circle,
                              ),
                              child: (cat.imageUrl != null &&
                                      cat.imageUrl!.trim().isNotEmpty)
                                  ? Image.network(
                                      AppConfig.resolveMediaUrl(cat.imageUrl!),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.texture,
                                        color: AppColors.earthBrown,
                                        size: 28,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.texture,
                                      color: AppColors.earthBrown,
                                      size: 28,
                                    ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              cat.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: AppTypography.bodySmall.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
            loading: () => const Center(
              child: CircularProgressIndicator(color: AppColors.earthBrown),
            ),
            error: (err, _) => _buildEmptySection('Categories currently unavailable'),
          ),
        ],
      ),
    );
  }

  Widget _buildFeaturedSection(
    AsyncValue<List<CustomerProduct>> featuredAsync,
    bool isMobile,
  ) {
    return ResponsiveContainer(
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
                    'SIGNATURE SELECTIONS',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.earthBrown,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    'Pure Cotton Sarees & Dhotis',
                    style: AppTypography.headlineSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => context.push('/products'),
                child: const Text('View All', style: TextStyle(color: AppColors.earthBrown)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          featuredAsync.when(
            data: (products) {
              if (products.isEmpty) {
                return _buildEmptySection('Products will be available soon.');
              }

              final colCount = ResponsiveLayout.getGridColumnCount(context);

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: colCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.65,
                ),
                itemBuilder: (context, index) {
                  return CustomerProductCard(product: products[index]);
                },
              );
            },
            loading: () => const SizedBox(
              height: 250,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.earthBrown),
              ),
            ),
            error: (err, _) => _buildEmptySection('Unable to load featured catalog'),
          ),
        ],
      ),
    );
  }

  Widget _buildHeritagePromo(bool isMobile) {
    return ResponsiveContainer(
      child: Container(
        padding: EdgeInsets.all(isMobile ? 24 : 40),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppColors.earthBrown, AppColors.earthBrownDark],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: AppDimensions.borderRadiusLarge,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.naturalBeige,
                      borderRadius: AppDimensions.borderRadiusSmall,
                    ),
                    child: Text(
                      'HERITAGE WEAVES',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w800,
                        fontSize: 10,
                        letterSpacing: 1.0,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Traditional Chettinad & Madurai Cotton',
                    style: (isMobile
                            ? AppTypography.headlineSmall
                            : AppTypography.displaySmall)
                        .copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Woven on slow traditional looms using 80s count combed cotton yarn for unparalleled softness, lightweight drape, and year-round breathability.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.warmCream,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton(
                    onPressed: () => context.push('/products'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.warmCream,
                      foregroundColor: AppColors.deepCharcoal,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusMedium,
                      ),
                    ),
                    child: const Text('Explore Traditional Weaves'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNewArrivalsSection(
    AsyncValue<List<CustomerProduct>> newArrivalsAsync,
    bool isMobile,
  ) {
    return ResponsiveContainer(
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
                    'FRESH OFF THE LOOM',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.earthBrown,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Text(
                    'New Arrivals',
                    style: AppTypography.headlineSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => context.push('/products'),
                child: const Text('View Catalog', style: TextStyle(color: AppColors.earthBrown)),
              ),
            ],
          ),
          const SizedBox(height: 20),
          newArrivalsAsync.when(
            data: (products) {
              if (products.isEmpty) {
                return _buildEmptySection('No new arrivals at this time.');
              }

              final colCount = ResponsiveLayout.getGridColumnCount(context);

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: products.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: colCount,
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.65,
                ),
                itemBuilder: (context, index) {
                  return CustomerProductCard(product: products[index]);
                },
              );
            },
            loading: () => const SizedBox(
              height: 250,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.earthBrown),
              ),
            ),
            error: (err, _) => _buildEmptySection('Unable to load new arrivals'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySection(String message) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.3),
        borderRadius: AppDimensions.borderRadiusMedium,
      ),
      alignment: Alignment.center,
      child: Text(
        message,
        style: AppTypography.bodyMedium.copyWith(color: AppColors.textTertiary),
      ),
    );
  }
}
