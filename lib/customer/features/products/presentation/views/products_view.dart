import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_product_card.dart';
import '../providers/products_provider.dart';

class ProductsView extends ConsumerStatefulWidget {
  final String? initialCategorySlug;
  final String? initialSearch;

  const ProductsView({
    super.key,
    this.initialCategorySlug,
    this.initialSearch,
  });

  @override
  ConsumerState<ProductsView> createState() => _ProductsViewState();
}

class _ProductsViewState extends ConsumerState<ProductsView> {
  late ProductFilterParams _filterParams;

  @override
  void initState() {
    super.initState();
    _filterParams = ProductFilterParams(
      categorySlug: widget.initialCategorySlug,
      search: widget.initialSearch,
      sort: 'createdAt,desc',
    );
  }

  @override
  void didUpdateWidget(covariant ProductsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategorySlug != oldWidget.initialCategorySlug ||
        widget.initialSearch != oldWidget.initialSearch) {
      setState(() {
        _filterParams = _filterParams.copyWith(
          categorySlug: widget.initialCategorySlug,
          search: widget.initialSearch,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(customerProductsProvider(_filterParams));
    final isMobile = ResponsiveLayout.isMobile(context);
    final colCount = ResponsiveLayout.getGridColumnCount(context);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header / Breadcrumb
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.initialCategorySlug != null
                          ? 'COLLECTION'
                          : 'STOREFRONT',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.earthBrown,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      widget.initialSearch != null
                          ? 'Results for "${widget.initialSearch}"'
                          : (widget.initialCategorySlug != null
                              ? widget.initialCategorySlug!
                                  .replaceAll('-', ' ')
                                  .toUpperCase()
                              : 'All Pure Cotton Products'),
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

                // Sort Dropdown
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppDimensions.borderRadiusMedium,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _filterParams.sort,
                      icon: const Icon(Icons.sort, size: 18),
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _filterParams = _filterParams.copyWith(sort: val);
                          });
                        }
                      },
                      items: const [
                        DropdownMenuItem(
                          value: 'createdAt,desc',
                          child: Text('Newest Arrivals'),
                        ),
                        DropdownMenuItem(
                          value: 'price,asc',
                          child: Text('Price: Low to High'),
                        ),
                        DropdownMenuItem(
                          value: 'price,desc',
                          child: Text('Price: High to Low'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Products Grid
            productsAsync.when(
              data: (products) {
                if (products.isEmpty) {
                  final isCategoryFilter = _filterParams.categorySlug != null &&
                      _filterParams.categorySlug!.isNotEmpty;
                  return Container(
                    height: 300,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.inventory_2_outlined,
                          size: 48,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isCategoryFilter
                              ? 'No products currently in this collection.'
                              : 'No products found matching your criteria.',
                          style: AppTypography.titleSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (isCategoryFilter) ...[
                          const SizedBox(height: 16),
                          OutlinedButton(
                            onPressed: () => context.go('/products'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.earthBrown,
                              side: const BorderSide(color: AppColors.earthBrown),
                            ),
                            child: const Text('Browse All Products'),
                          ),
                        ],
                      ],
                    ),
                  );
                }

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
                height: 350,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.earthBrown),
                ),
              ),
              error: (err, _) => Container(
                height: 200,
                alignment: Alignment.center,
                child: Text(
                  'Failed to load products. Please check connection.',
                  style: AppTypography.bodyMedium.copyWith(color: Colors.red),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
