import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_product_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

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
    _bannerTimer = Timer.periodic(const Duration(seconds: 6), (timer) {
      if (_bannerController.hasClients) {
        final next = _currentBannerIndex + 1;
        _bannerController.animateToPage(
          next,
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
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
    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: isMobile ? AppSpacing.md : AppSpacing.lg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. Editorial Split Hero Card
            _buildHeroSection(bannersAsync, isMobile),
            const SizedBox(height: AppSpacing.xxl),

            // 2. Shop by Category
            _buildCategorySection(categoriesAsync, isMobile),
            const SizedBox(height: AppSpacing.xxl),

            // 3. Featured Cotton Pieces
            _buildFeaturedSection(featuredAsync, isMobile),
            const SizedBox(height: AppSpacing.xxl),

            // 4. Farm-to-Loom Transparency Split Banner (from live traceability API)
            _buildTransparencyBanner(
              ref.watch(homeTraceabilityPassportProvider),
              isMobile,
            ),
            const SizedBox(height: AppSpacing.xxl),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroSection(
    AsyncValue<List<CustomerBanner>> bannersAsync,
    bool isMobile,
  ) {
    return bannersAsync.when(
      loading: () => Container(
        height: isMobile ? 320 : 380,
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: AppSpacing.roundedXl,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: AppColors.earthBrown),
      ),
      error: (_, _) => Container(
        padding: const EdgeInsets.all(AppSpacing.xl),
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: AppSpacing.roundedXl,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 32,
              color: AppColors.earthBrown,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Unable to load featured banners',
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton.icon(
              onPressed: () => ref.invalidate(activeBannersProvider),
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (banners) {
        if (banners.isEmpty) {
          return const SizedBox.shrink();
        }

        if (banners.length == 1) {
          final b = banners.first;
          final resolvedImg =
              (isMobile &&
                  b.mobileImageUrl != null &&
                  b.mobileImageUrl!.trim().isNotEmpty)
              ? b.mobileImageUrl!
              : b.imageUrl;
          return _buildSplitHeroCard(
            isMobile: isMobile,
            eyebrow: 'Featured Collection',
            title: b.title,
            subtitle: b.subtitle ?? '',
            imageUrl: resolvedImg,
            targetUrl: (b.targetUrl != null && b.targetUrl!.isNotEmpty)
                ? b.targetUrl!
                : '/products',
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: isMobile ? 510 : 390,
              child: PageView.builder(
                controller: _bannerController,
                itemCount: banners.length * 1000,
                onPageChanged: (idx) {
                  setState(() => _currentBannerIndex = idx);
                },
                itemBuilder: (context, idx) {
                  final b = banners[idx % banners.length];
                  final resolvedImg =
                      (isMobile &&
                          b.mobileImageUrl != null &&
                          b.mobileImageUrl!.trim().isNotEmpty)
                      ? b.mobileImageUrl!
                      : b.imageUrl;
                  return _buildSplitHeroCard(
                    isMobile: isMobile,
                    eyebrow: 'Featured Collection',
                    title: b.title,
                    subtitle: b.subtitle ?? '',
                    imageUrl: resolvedImg,
                    targetUrl: (b.targetUrl != null && b.targetUrl!.isNotEmpty)
                        ? b.targetUrl!
                        : '/products',
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(banners.length, (i) {
                final selected = (_currentBannerIndex % banners.length) == i;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: selected ? 20 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.earthBrown
                        : AppColors.naturalBeige,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSplitHeroCard({
    required bool isMobile,
    required String eyebrow,
    required String title,
    required String subtitle,
    required String? imageUrl,
    required String targetUrl,
  }) {
    final textBlock = Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.xxl),
      color: AppColors.warmCream,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.naturalBeige.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              eyebrow,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.earthBrownDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          SizedBox(height: isMobile ? AppSpacing.sm : AppSpacing.md),
          Text(
            title,
            maxLines: isMobile ? 2 : 3,
            overflow: TextOverflow.ellipsis,
            style:
                (isMobile
                        ? AppTypography.headlineMedium
                        : AppTypography.displayLarge)
                    .copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                    ),
          ),
          if (subtitle.trim().isNotEmpty) ...[
            SizedBox(height: isMobile ? AppSpacing.xs : AppSpacing.md),
            Text(
              subtitle.trim(),
              maxLines: isMobile ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
          SizedBox(height: isMobile ? AppSpacing.md : AppSpacing.lg),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              ElevatedButton(
                onPressed: () => context.push(targetUrl),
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
                child: Text(
                  'Shop Collection',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.cottonWhite,
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.push('/traceability'),
                icon: const Icon(Icons.qr_code_2, size: 18),
                label: Text(
                  'Trace Your Cotton',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.deepCharcoal,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.deepCharcoal,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 14,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final resolvedUrl = (imageUrl != null && imageUrl.trim().isNotEmpty)
        ? AppConfig.resolveMediaUrl(imageUrl)
        : '';

    final heroFallback = Container(
      color: AppColors.surfaceVariant,
      alignment: Alignment.center,
      child: const Icon(
        Icons.spa_outlined,
        size: 56,
        color: AppColors.earthBrown,
      ),
    );

    final heroImage = resolvedUrl.isNotEmpty
        ? Image.network(
            resolvedUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => heroFallback,
          )
        : heroFallback;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 180, child: heroImage),
                Expanded(
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: textBlock,
                  ),
                ),
              ],
            )
          : SizedBox(
              height: 380,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(flex: 48, child: textBlock),
                  Expanded(flex: 52, child: heroImage),
                ],
              ),
            ),
    );
  }

  Widget _buildCategorySection(
    AsyncValue<List<CustomerCategory>> categoriesAsync,
    bool isMobile,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Shop by Category',
          subtitle:
              'Natural weaves tailored for bedroom, bath, and daily wear.',
          actionLabel: 'View All Categories',
          onAction: () => context.push('/categories'),
        ),
        const SizedBox(height: AppSpacing.md),
        categoriesAsync.when(
          loading: () => const SizedBox(
            height: 180,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.earthBrown),
            ),
          ),
          error: (_, _) =>
              _buildEmptySection('Categories currently unavailable.'),
          data: (categories) {
            final active = categories.where((c) => c.active).toList();
            if (active.isEmpty) {
              return _buildEmptySection('No active categories available.');
            }
            final displayCats = active.take(4).toList();
            final screenWidth = MediaQuery.of(context).size.width;
            final cols = screenWidth >= 960 ? 4 : 2;

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayCats.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: isMobile ? AppSpacing.sm : AppSpacing.md,
                mainAxisSpacing: isMobile ? AppSpacing.sm : AppSpacing.md,
                childAspectRatio: isMobile ? 0.92 : 1.05,
              ),
              itemBuilder: (context, index) => _CategoryCard(
                category: displayCats[index],
                isMobile: isMobile,
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildFeaturedSection(
    AsyncValue<List<CustomerProduct>> featuredAsync,
    bool isMobile,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Featured Cotton Pieces',
          subtitle: 'GOTS-certified weaves from our Pollachi and Tiruppur partner looms.',
          actionLabel: 'Browse All',
          onAction: () => context.push('/products'),
        ),
        const SizedBox(height: AppSpacing.md),
        featuredAsync.when(
          loading: () => const SizedBox(
            height: 240,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.earthBrown),
            ),
          ),
          error: (_, _) =>
              _buildEmptySection('Unable to load featured catalog.'),
          data: (products) {
            if (products.isEmpty) {
              return _buildEmptySection('Products will be available soon.');
            }
            final displayProducts = products.take(4).toList();
            final screenWidth = MediaQuery.of(context).size.width;
            final cols = screenWidth >= 1024 ? 4 : 2;
            final isCompact = screenWidth < 640;

            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: displayProducts.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: isCompact ? AppSpacing.sm : AppSpacing.md,
                mainAxisSpacing: isCompact ? AppSpacing.sm : AppSpacing.md,
                childAspectRatio: isCompact ? 0.58 : 0.72,
              ),
              itemBuilder: (context, index) =>
                  CustomerProductCard(product: displayProducts[index]),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTransparencyBanner(
    AsyncValue<CustomerCottonLotPassport?> passportAsync,
    bool isMobile,
  ) {
    return passportAsync.when(
      loading: () => Container(
        height: isMobile ? 220 : 310,
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: AppSpacing.roundedXl,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(color: AppColors.earthBrown),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (passport) {
        if (passport == null) {
          return const SizedBox.shrink();
        }

        String? stageImageUrl;
        for (final stage in passport.stageLogs) {
          final img = stage.primaryImageUrl;
          if (img != null && img.trim().isNotEmpty) {
            stageImageUrl = AppConfig.resolveMediaUrl(img);
            break;
          }
        }

        final imageFallback = Container(
          color: AppColors.surfaceVariant,
          alignment: Alignment.center,
          child: const Icon(
            Icons.verified_outlined,
            size: 56,
            color: AppColors.earthBrown,
          ),
        );

        final imagePanel = (stageImageUrl != null && stageImageUrl.isNotEmpty)
            ? Image.network(
                stageImageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => imageFallback,
              )
            : imageFallback;

        final originText = passport.farmLocation != null &&
                passport.farmLocation!.trim().isNotEmpty
            ? '${passport.farmOrigin} (${passport.farmLocation!.trim()})'
            : passport.farmOrigin;

        final headline = passport.linkedProductName != null &&
                passport.linkedProductName!.trim().isNotEmpty
            ? '${passport.cottonVariety} · ${passport.linkedProductName!.trim()}'
            : '${passport.cottonVariety} — Lot ${passport.lotCode}';

        final description = (passport.notes != null &&
                passport.notes!.trim().isNotEmpty)
            ? passport.notes!.trim()
            : 'Harvested at $originText · Stage: ${passport.currentStageLabel}'
                  '${passport.certificationLabel != null && passport.certificationLabel!.trim().isNotEmpty ? ' · ${passport.certificationLabel!.trim()}' : ''}.';

        final copyPanel = Container(
          padding: EdgeInsets.all(isMobile ? AppSpacing.lg : AppSpacing.xxl),
          color: AppColors.warmCream,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'FARM-TO-LOOM PASSPORT · ${passport.lotCode}'.toUpperCase(),
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.earthBrown,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                headline,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    (isMobile
                            ? AppTypography.headlineSmall
                            : AppTypography.displaySmall)
                        .copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                        ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                description,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              ElevatedButton.icon(
                onPressed: () => context.push(
                  '/traceability?q=${Uri.encodeComponent(passport.lotCode)}',
                ),
                icon: const Icon(Icons.verified_outlined, size: 18),
                label: Text(
                  'Explore Traceability Passport',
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
        );

        return Container(
          decoration: BoxDecoration(
            color: AppColors.warmCream,
            borderRadius: AppSpacing.roundedXl,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: isMobile
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: 200, child: imagePanel),
                    copyPanel,
                  ],
                )
              : SizedBox(
                  height: 310,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(flex: 42, child: imagePanel),
                      Expanded(flex: 58, child: copyPanel),
                    ],
                  ),
                ),
        );
      },
    );
  }

  Widget _buildEmptySection(String message) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.4),
        borderRadius: AppSpacing.roundedMd,
      ),
      alignment: Alignment.center,
      child: Text(
        message,
        style: AppTypography.bodyMedium.copyWith(color: AppColors.textTertiary),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );

    final actionWidget = InkWell(
      onTap: onAction,
      borderRadius: AppSpacing.roundedSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              actionLabel,
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 4),
            const Icon(
              Icons.arrow_forward,
              size: 15,
              color: AppColors.deepCharcoal,
            ),
          ],
        ),
      ),
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleBlock,
          const SizedBox(height: AppSpacing.xs),
          Align(alignment: Alignment.centerRight, child: actionWidget),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: AppSpacing.md),
        actionWidget,
      ],
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final CustomerCategory category;
  final bool isMobile;

  const _CategoryCard({
    required this.category,
    this.isMobile = false,
  });

  @override
  Widget build(BuildContext context) {
    final productCount = category.productCount ?? 0;
    final subtitleText = productCount > 0
        ? '$productCount products'
        : 'Explore weaves';
    final hasImage =
        category.imageUrl != null && category.imageUrl!.trim().isNotEmpty;

    if (isMobile) {
      return InkWell(
        onTap: () => context.push('/categories/${category.slug}'),
        borderRadius: AppSpacing.roundedLg,
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppSpacing.roundedLg,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 88,
                height: 88,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.warmCream,
                  border: Border.all(
                    color: AppColors.naturalBeige.withValues(alpha: 0.75),
                    width: 1.5,
                  ),
                ),
                child: ClipOval(
                  child: hasImage
                      ? Image.network(
                          AppConfig.resolveMediaUrl(category.imageUrl!),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(
                              Icons.texture,
                              color: AppColors.earthBrown,
                              size: 28,
                            ),
                          ),
                        )
                      : const Center(
                          child: Icon(
                            Icons.texture,
                            color: AppColors.earthBrown,
                            size: 28,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                category.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.titleSmall.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitleText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      onTap: () => context.push('/categories/${category.slug}'),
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
              child: Container(
                color: AppColors.warmCream,
                child: hasImage
                    ? Image.network(
                        AppConfig.resolveMediaUrl(category.imageUrl!),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Center(
                          child: Icon(
                            Icons.texture,
                            color: AppColors.earthBrown,
                            size: 32,
                          ),
                        ),
                      )
                    : const Center(
                        child: Icon(
                          Icons.texture,
                          color: AppColors.earthBrown,
                          size: 32,
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          category.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleLarge.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  const Icon(
                    Icons.arrow_forward,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
