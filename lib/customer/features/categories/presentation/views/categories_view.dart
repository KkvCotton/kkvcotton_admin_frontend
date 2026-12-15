import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/presentation/providers/home_provider.dart';

class CategoriesView extends ConsumerWidget {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categoriesAsync = ref.watch(categoryTreeProvider);
    final isMobile = ResponsiveLayout.isMobile(context);
    final colCount = isMobile
        ? 1
        : (ResponsiveLayout.isTablet(context) ? 2 : 3);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'TAXONOMY & HERITAGE',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.earthBrown,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'All Cotton Collections',
              style:
                  (isMobile
                          ? AppTypography.headlineSmall
                          : AppTypography.headlineMedium)
                      .copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepCharcoal,
                      ),
            ),
            const SizedBox(height: 24),

            categoriesAsync.when(
              data: (categories) {
                final activeCategories = categories
                    .where((c) => c.active)
                    .toList();
                if (activeCategories.isEmpty) {
                  return Container(
                    height: 200,
                    alignment: Alignment.center,
                    child: Text(
                      'No categories found.',
                      style: AppTypography.bodyMedium,
                    ),
                  );
                }

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: activeCategories.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: colCount,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: isMobile ? 2.4 : 1.8,
                  ),
                  itemBuilder: (context, index) {
                    final cat = activeCategories[index];
                    final targetSlug = cat.slug.isNotEmpty
                        ? cat.slug
                        : cat.name
                              .toLowerCase()
                              .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
                              .replaceAll(RegExp(r'^-+|-+$'), '');
                    return InkWell(
                      onTap: () => context.push('/categories/$targetSlug'),
                      borderRadius: AppDimensions.borderRadiusMedium,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppColors.surfaceCard,
                          borderRadius: AppDimensions.borderRadiusMedium,
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 64,
                              height: 64,
                              clipBehavior: Clip.antiAlias,
                              decoration: const BoxDecoration(
                                color: AppColors.warmCream,
                                shape: BoxShape.circle,
                              ),
                              child:
                                  (cat.imageUrl != null &&
                                      cat.imageUrl!.trim().isNotEmpty)
                                  ? Image.network(
                                      AppConfig.resolveMediaUrl(cat.imageUrl!),
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => const Icon(
                                        Icons.texture,
                                        size: 32,
                                        color: AppColors.earthBrown,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.texture,
                                      size: 32,
                                      color: AppColors.earthBrown,
                                    ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cat.name,
                                    style: AppTypography.titleMedium.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.deepCharcoal,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    cat.description ?? '100% pure handcrafted cotton handloom textiles.',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        'Explore Collection',
                                        style: AppTypography.bodySmall.copyWith(
                                          color: AppColors.earthBrown,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.arrow_forward,
                                        size: 14,
                                        color: AppColors.earthBrown,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const SizedBox(
                height: 250,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.earthBrown),
                ),
              ),
              error: (err, _) => Container(
                height: 200,
                alignment: Alignment.center,
                child: const Text('Failed to load categories.'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
