import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/presentation/providers/home_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class CategoriesView extends ConsumerWidget {
  const CategoriesView({super.key});

  String _slugFor(CustomerCategory cat) {
    if (cat.slug.isNotEmpty) return cat.slug;
    return cat.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoryTreeProvider);
    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: isMobile ? AppSpacing.lg : AppSpacing.xl,
        ),
        child: categoriesAsync.when(
          loading: () => const SizedBox(
            height: 300,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.earthBrown),
            ),
          ),
          error: (err, _) => Container(
            height: 220,
            alignment: Alignment.center,
            child: Text(
              'Failed to load categories.',
              style: AppTypography.bodyMedium.copyWith(color: AppColors.error),
            ),
          ),
          data: (categories) {
            final activeCategories =
                categories.where((c) => c.active).toList();
            final totalProducts = activeCategories.fold<int>(
              0,
              (sum, c) => sum + (c.productCount ?? 0),
            );
            final screenWidth = MediaQuery.of(context).size.width;
            final colCount =
                screenWidth >= 980 ? 3 : (screenWidth >= 640 ? 2 : 1);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.end,
                  spacing: AppSpacing.md,
                  runSpacing: AppSpacing.md,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TEXTILE DIRECTORY',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.earthBrown,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'All Cotton Categories',
                          style: (isMobile
                                  ? AppTypography.headlineLarge
                                  : AppTypography.displayMedium)
                              .copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Explore ${activeCategories.length} curated weave families crafted from 100% single-origin organic cotton.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/products'),
                      icon: const Icon(Icons.tune, size: 16),
                      label: Text(
                        totalProducts > 0
                            ? 'Filter All $totalProducts Products'
                            : 'Browse All Products',
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.deepCharcoal,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 12,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppSpacing.roundedMd,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xl),
                if (activeCategories.isEmpty)
                  Container(
                    height: 220,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.warmCream.withValues(alpha: 0.4),
                      borderRadius: AppSpacing.roundedLg,
                    ),
                    child: Text(
                      'No active categories found.',
                      style: AppTypography.bodyMedium,
                    ),
                  )
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: activeCategories.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: colCount,
                      crossAxisSpacing: AppSpacing.lg,
                      mainAxisSpacing: AppSpacing.lg,
                      childAspectRatio: colCount == 1 ? 1.15 : 1.02,
                    ),
                    itemBuilder: (context, index) {
                      final cat = activeCategories[index];
                      return _CategoryDirectoryCard(
                        category: cat,
                        onTap: () => context.push('/categories/${_slugFor(cat)}'),
                      );
                    },
                  ),
                const SizedBox(height: AppSpacing.xl),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CategoryDirectoryCard extends StatelessWidget {
  final CustomerCategory category;
  final VoidCallback onTap;

  const _CategoryDirectoryCard({
    required this.category,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final itemCount = category.productCount ?? 0;
    final descriptionText =
        (category.description != null && category.description!.trim().isNotEmpty)
            ? category.description!.trim()
            : '100% pure handcrafted organic cotton textiles woven in Tamil Nadu.';
    final shortWord = category.name.trim().split(RegExp(r'\s+')).first;

    return InkWell(
      onTap: onTap,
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
              flex: 56,
              child: Container(
                color: AppColors.warmCream,
                child: (category.imageUrl != null &&
                        category.imageUrl!.trim().isNotEmpty)
                    ? Image.network(
                        AppConfig.resolveMediaUrl(category.imageUrl!),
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
            ),
            Expanded(
              flex: 44,
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                category.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.headlineSmall.copyWith(
                                  color: AppColors.deepCharcoal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.warmCream,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '$itemCount items',
                                style: AppTypography.labelSmall.copyWith(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          descriptionText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Explore $shortWord',
                          style: AppTypography.labelLarge.copyWith(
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
          ],
        ),
      ),
    );
  }
}
