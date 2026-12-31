import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/presentation/providers/home_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_product_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import '../providers/products_provider.dart';
import '../widgets/product_filter_drawer.dart';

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
  static const int _pageSize = 6;

  CatalogFilterCriteria? _criteriaState;
  String? _sortState;
  int? _currentPageState;

  CatalogFilterCriteria get _criteria =>
      _criteriaState ??= _criteriaFromWidget(widget);
  set _criteria(CatalogFilterCriteria value) => _criteriaState = value;

  String get _sort => _sortState ??= 'createdAt,desc';
  set _sort(String value) => _sortState = value;

  int get _currentPage => _currentPageState ??= 1;
  set _currentPage(int value) => _currentPageState = value;

  @override
  void initState() {
    super.initState();
    _criteria = _criteriaFromWidget(widget);
  }

  CatalogFilterCriteria _criteriaFromWidget(ProductsView source) {
    final slugs = <String>{};
    if (source.initialCategorySlug != null &&
        source.initialCategorySlug!.trim().isNotEmpty) {
      slugs.add(source.initialCategorySlug!.trim());
    }
    return CatalogFilterCriteria(
      categorySlugs: slugs,
      searchQuery: source.initialSearch?.trim() ?? '',
    );
  }

  @override
  void didUpdateWidget(covariant ProductsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialCategorySlug != oldWidget.initialCategorySlug ||
        widget.initialSearch != oldWidget.initialSearch) {
      setState(() {
        _criteria = _criteriaFromWidget(widget);
        _currentPage = 1;
      });
    }
  }

  void _clearAllFilters() {
    setState(() {
      _criteria = const CatalogFilterCriteria();
      _currentPage = 1;
    });
  }

  String _resolveCategoryDisplayName(
    String slug,
    List<CustomerCategory> categories,
  ) {
    final normTarget = CatalogFilterCriteria.normSlug(slug);
    for (final cat in categories) {
      if (CatalogFilterCriteria.normSlug(cat.slug) == normTarget ||
          CatalogFilterCriteria.normSlug(cat.name) == normTarget) {
        return cat.name;
      }
    }
    final words = slug
        .split(RegExp(r'[-_]+'))
        .where((w) => w.trim().isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}');
    return words.isEmpty ? 'Cotton Collection' : words.join(' ');
  }

  Future<void> _openFilterDrawer(
    List<CustomerProduct> allProducts,
    List<CustomerCategory> categories,
  ) async {
    final result = await showCustomerFilterDrawer(
      context: context,
      initialCriteria: _criteria,
      allProducts: allProducts,
      categories: categories,
    );
    if (result != null && mounted) {
      setState(() {
        _criteria = result;
        _currentPage = 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final catalogParams = ProductFilterParams(sort: _sort, size: 100);
    final productsAsync = ref.watch(customerProductsProvider(catalogParams));
    final categoriesAsync = ref.watch(categoryTreeProvider);
    final categories =
        (categoriesAsync.valueOrNull ?? const <CustomerCategory>[])
            .where((c) => c.active)
            .toList();
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
        child: productsAsync.when(
          loading: () => const SizedBox(
            height: 360,
            child: Center(
              child: CircularProgressIndicator(color: AppColors.earthBrown),
            ),
          ),
          error: (_, _) => CustomerEmptyStateCard(
            icon: Icons.cloud_off_outlined,
            title: 'Unable to load products',
            description:
                'We could not connect to the cotton catalog right now. Please check your connection and try again.',
            primaryLabel: 'Retry',
            onPrimaryTap: () =>
                ref.invalidate(customerProductsProvider(catalogParams)),
            secondaryLabel: 'Return Home',
            onSecondaryTap: () => context.go('/'),
          ),
          data: (allProducts) {
            final filteredProducts = allProducts
                .where((p) => _criteria.matches(p, categories))
                .toList();

            final totalFiltered = filteredProducts.length;
            final totalPages =
                totalFiltered == 0 ? 1 : (totalFiltered / _pageSize).ceil();
            final safePage = _currentPage.clamp(1, totalPages);
            final startIndex = (safePage - 1) * _pageSize;
            final endIndex = (startIndex + _pageSize).clamp(0, totalFiltered);
            final pageProducts = totalFiltered == 0
                ? const <CustomerProduct>[]
                : filteredProducts.sublist(startIndex, endIndex);

            final gridCols = screenWidth >= 1024 ? 3 : 2;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCatalogHeader(
                  isMobile: isMobile,
                  allProducts: allProducts,
                  categories: categories,
                  totalFiltered: totalFiltered,
                  rangeStart: totalFiltered == 0 ? 0 : startIndex + 1,
                  rangeEnd: endIndex,
                ),
                const SizedBox(height: AppSpacing.md),
                _buildCategoryPillsRow(allProducts, categories),
                if (_criteria.hasRefineFilters) ...[
                  const SizedBox(height: AppSpacing.md),
                  _buildActiveFilterChips(),
                ],
                const SizedBox(height: AppSpacing.lg),
                _buildProductGrid(pageProducts, gridCols, categories),
                if (totalFiltered > 0) ...[
                  const SizedBox(height: AppSpacing.xl),
                  _buildPaginationFooter(
                    isMobile: isMobile,
                    currentPage: safePage,
                    totalPages: totalPages,
                    totalFiltered: totalFiltered,
                  ),
                ],
                const SizedBox(height: AppSpacing.lg),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCatalogHeader({
    required bool isMobile,
    required List<CustomerProduct> allProducts,
    required List<CustomerCategory> categories,
    required int totalFiltered,
    required int rangeStart,
    required int rangeEnd,
  }) {
    final subtitle = totalFiltered == 0
        ? 'Showing 0 traceable textiles woven in Coimbatore'
        : 'Showing $rangeStart–$rangeEnd of $totalFiltered traceable textiles woven in Coimbatore';

    final refineCount = _criteria.refineChipCount;
    final refineCountSuffix = refineCount > 0 ? ' ($refineCount)' : '';

    final refineButton = SizedBox(
      height: 40,
      child: OutlinedButton.icon(
        onPressed: () => _openFilterDrawer(allProducts, categories),
        icon: Icon(
          Icons.tune,
          size: 16,
          color: refineCount > 0
              ? AppColors.cottonWhite
              : AppColors.deepCharcoal,
        ),
        label: Text(
          'Filter & Refine$refineCountSuffix',
          style: AppTypography.labelMedium.copyWith(
            color: refineCount > 0
                ? AppColors.cottonWhite
                : AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: OutlinedButton.styleFrom(
          backgroundColor:
              refineCount > 0 ? AppColors.earthBrownDark : AppColors.surface,
          side: BorderSide(
            color:
                refineCount > 0 ? AppColors.earthBrownDark : AppColors.border,
          ),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.roundedMd,
          ),
        ),
      ),
    );

    final sortWidget = AppDropdown<String>(
      value: _sort,
      width: 170,
      height: 40,
      items: const [
        DropdownMenuItem(value: 'createdAt,desc', child: Text('Sort: Featured')),
        DropdownMenuItem(value: 'id,desc', child: Text('Newest Arrivals')),
        DropdownMenuItem(value: 'price,asc', child: Text('Price: Low to High')),
        DropdownMenuItem(value: 'price,desc', child: Text('Price: High to Low')),
      ],
      onChanged: (val) {
        if (val != null) {
          setState(() {
            _sort = val;
            _currentPage = 1;
          });
        }
      },
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'COTTON CATALOG',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.earthBrown,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'All Organic Cotton Products',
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
          subtitle,
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          titleBlock,
          const SizedBox(height: AppSpacing.md),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [refineButton, sortWidget],
          ),
        ],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: titleBlock),
        const SizedBox(width: AppSpacing.lg),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [refineButton, sortWidget],
        ),
      ],
    );
  }

  Widget _buildCategoryPillsRow(
    List<CustomerProduct> allProducts,
    List<CustomerCategory> categories,
  ) {
    final isAllSelected = _criteria.categorySlugs.isEmpty;

    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        _CategoryFilterPill(
          label: 'All (${allProducts.length})',
          selected: isAllSelected,
          onTap: () => setState(() {
            _criteria = _criteria.copyWith(categorySlugs: const <String>{});
            _currentPage = 1;
          }),
        ),
        for (final cat in categories)
          Builder(
            builder: (context) {
              final slug = CatalogFilterCriteria.slugForCategory(cat);
              final normSlug = CatalogFilterCriteria.normSlug(slug);
              final isSelected = _criteria.categorySlugs.any(
                (s) => CatalogFilterCriteria.normSlug(s) == normSlug,
              );
              final count = allProducts
                  .where(
                    (p) => CatalogFilterCriteria.matchesSingleCategorySlug(
                      p,
                      slug,
                      categories,
                    ),
                  )
                  .length;
              return _CategoryFilterPill(
                label: '${cat.name} ($count)',
                selected: isSelected,
                onTap: () => setState(() {
                  final next = <String>{};
                  if (!isSelected) {
                    next.add(slug);
                  }
                  _criteria = _criteria.copyWith(categorySlugs: next);
                  _currentPage = 1;
                }),
              );
            },
          ),
      ],
    );
  }

  String _formatPriceLabel() {
    final minP = _criteria.minPrice;
    final maxP = _criteria.maxPrice;
    if (minP == null && maxP != null) {
      return 'Under ₹${maxP.round()}';
    }
    if (minP != null && maxP == null) {
      return 'Above ₹${minP.round()}';
    }
    if (minP != null && maxP != null) {
      return '₹${minP.round()} – ₹${maxP.round()}';
    }
    return '';
  }

  Widget _buildActiveFilterChips() {
    final chips = <Widget>[];

    for (final tag in _criteria.weaveTags) {
      chips.add(
        _RemovableFilterChip(
          label: tag,
          onRemove: () => setState(() {
            final next = Set<String>.from(_criteria.weaveTags)..remove(tag);
            _criteria = _criteria.copyWith(weaveTags: next);
            _currentPage = 1;
          }),
        ),
      );
    }

    if (_criteria.hasPriceFilter) {
      chips.add(
        _RemovableFilterChip(
          label: _formatPriceLabel(),
          onRemove: () => setState(() {
            _criteria = _criteria.copyWith(
              clearMinPrice: true,
              clearMaxPrice: true,
            );
            _currentPage = 1;
          }),
        ),
      );
    }

    for (final cert in _criteria.certifications) {
      chips.add(
        _RemovableFilterChip(
          label: cert,
          onRemove: () => setState(() {
            final next = Set<String>.from(_criteria.certifications)
              ..remove(cert);
            _criteria = _criteria.copyWith(certifications: next);
            _currentPage = 1;
          }),
        ),
      );
    }

    if (_criteria.inStockOnly) {
      chips.add(
        _RemovableFilterChip(
          label: 'In Stock & Ready to Ship',
          onRemove: () => setState(() {
            _criteria = _criteria.copyWith(inStockOnly: false);
            _currentPage = 1;
          }),
        ),
      );
    }

    if (_criteria.searchQuery.trim().isNotEmpty) {
      chips.add(
        _RemovableFilterChip(
          label: 'Search: "${_criteria.searchQuery.trim()}"',
          onRemove: () => setState(() {
            _criteria = _criteria.copyWith(searchQuery: '');
            _currentPage = 1;
          }),
        ),
      );
    }

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.xs,
      children: [
        Text(
          'Active Filters:',
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        ...chips,
        InkWell(
          onTap: _clearAllFilters,
          borderRadius: AppSpacing.roundedSm,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Text(
              'Clear all',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProductGrid(
    List<CustomerProduct> products,
    int colCount,
    List<CustomerCategory> categories,
  ) {
    if (products.isEmpty) {
      if (_criteria.categorySlugs.length == 1 && !_criteria.hasRefineFilters) {
        final categoryName = _resolveCategoryDisplayName(
          _criteria.categorySlugs.first,
          categories,
        );
        return CustomerEmptyStateCard(
          icon: Icons.category_outlined,
          title: 'No products in this category yet',
          description:
              'Our $categoryName weave is currently on the loom in Coimbatore and has no active pieces listed right now. Explore our other organic cotton categories or browse the full catalog.',
          primaryLabel: 'Browse All Categories',
          onPrimaryTap: () => context.go('/categories'),
          secondaryLabel: 'Explore All Products',
          onSecondaryTap: () {
            _clearAllFilters();
            if (widget.initialCategorySlug != null) {
              context.go('/products');
            }
          },
        );
      }

      return CustomerEmptyStateCard(
        icon: Icons.inventory_2_outlined,
        title: 'No products found matching your filters',
        description:
            'Try adjusting your weave tags, price range, or certifications in Filter & Refine, or browse all curated categories.',
        primaryLabel: 'Reset Filters',
        onPrimaryTap: () {
          if (_criteria.hasAnyFilter) {
            _clearAllFilters();
          } else {
            context.go('/products');
          }
        },
        secondaryLabel: 'Browse All Categories',
        onSecondaryTap: () => context.go('/categories'),
      );
    }

    final isCompact = MediaQuery.sizeOf(context).width < 640;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: products.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: colCount,
        crossAxisSpacing: isCompact ? AppSpacing.sm : AppSpacing.lg,
        mainAxisSpacing: isCompact ? AppSpacing.sm : AppSpacing.lg,
        childAspectRatio: isCompact ? 0.56 : 0.70,
      ),
      itemBuilder: (context, index) => CustomerProductCard(
        product: products[index],
        catalogStyle: true,
      ),
    );
  }

  Widget _buildPaginationFooter({
    required bool isMobile,
    required int currentPage,
    required int totalPages,
    required int totalFiltered,
  }) {
    final pageNumbers = <int>[];
    final startPage = (currentPage - 1).clamp(1, totalPages);
    final endPage = (startPage + 2).clamp(1, totalPages);
    final adjustedStart = (endPage - 2).clamp(1, totalPages);
    for (var p = adjustedStart; p <= endPage; p++) {
      pageNumbers.add(p);
    }

    final summaryText = Text(
      'Page $currentPage of $totalPages · $totalFiltered product${totalFiltered == 1 ? '' : 's'} total',
      style: AppTypography.bodySmall.copyWith(
        color: AppColors.textSecondary,
      ),
    );

    final controls = Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _PaginationNavButton(
          label: 'Previous',
          enabled: currentPage > 1,
          onTap: () => setState(() => _currentPage = currentPage - 1),
        ),
        for (final p in pageNumbers)
          _PaginationPageButton(
            page: p,
            selected: p == currentPage,
            onTap: () => setState(() => _currentPage = p),
          ),
        _PaginationNavButton(
          label: 'Next',
          enabled: currentPage < totalPages,
          onTap: () => setState(() => _currentPage = currentPage + 1),
        ),
      ],
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          summaryText,
          const SizedBox(height: AppSpacing.sm),
          controls,
        ],
      );
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        summaryText,
        controls,
      ],
    );
  }
}

class _CategoryFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryFilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.earthBrownDark : AppColors.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? AppColors.earthBrownDark : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: selected ? AppColors.cottonWhite : AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _PaginationNavButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _PaginationNavButton({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: AppSpacing.roundedMd,
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: enabled ? AppColors.deepCharcoal : AppColors.textDisabled,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _PaginationPageButton extends StatelessWidget {
  final int page;
  final bool selected;
  final VoidCallback onTap;

  const _PaginationPageButton({
    required this.page,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedMd,
      child: Container(
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? AppColors.earthBrownDark : AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color:
                selected ? AppColors.earthBrownDark : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          '$page',
          style: AppTypography.labelMedium.copyWith(
            color: selected ? AppColors.cottonWhite : AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _RemovableFilterChip extends StatelessWidget {
  final String label;
  final VoidCallback onRemove;

  const _RemovableFilterChip({
    required this.label,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: AppTypography.labelSmall.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 6),
          InkWell(
            onTap: onRemove,
            child: const Icon(
              Icons.close,
              size: 13,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
