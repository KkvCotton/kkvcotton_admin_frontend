import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

const List<String> kDefaultWeaveTags = [
  '300 TC Percale',
  '220 TC Mulmul',
  'Handspun Khadi',
  '550 GSM Terry',
  'Brushed Flannel',
];

const List<String> kCertificationOptions = [
  'GOTS Certified Organic',
  'Rain-Fed Surabhi Cotton',
  'Unbleached & Undyed',
  'Solar-Powered Loom',
];

/// Immutable storefront catalog filter specification shared between
/// [ProductsView] and the right-side Filter & Refine drawer.
class CatalogFilterCriteria {
  final Set<String> categorySlugs;
  final Set<String> weaveTags;
  final double? minPrice;
  final double? maxPrice;
  final Set<String> certifications;
  final bool inStockOnly;
  final String searchQuery;

  const CatalogFilterCriteria({
    this.categorySlugs = const <String>{},
    this.weaveTags = const <String>{},
    this.minPrice,
    this.maxPrice,
    this.certifications = const <String>{},
    this.inStockOnly = false,
    this.searchQuery = '',
  });

  bool get hasPriceFilter => minPrice != null || maxPrice != null;

  bool get hasRefineFilters =>
      weaveTags.isNotEmpty ||
      hasPriceFilter ||
      certifications.isNotEmpty ||
      inStockOnly ||
      searchQuery.trim().isNotEmpty;

  bool get hasAnyFilter => categorySlugs.isNotEmpty || hasRefineFilters;

  /// Count of active filter selections displayed in the drawer header badge.
  int get drawerActiveCount {
    int count = 0;
    if (categorySlugs.isNotEmpty) count += categorySlugs.length;
    if (weaveTags.isNotEmpty) count += weaveTags.length;
    if (hasPriceFilter) count += 1;
    if (certifications.isNotEmpty) count += certifications.length;
    if (inStockOnly) count += 1;
    return count;
  }

  /// Count of active refine-only filters displayed on the Filter & Refine CTA.
  int get refineChipCount {
    int count = 0;
    if (weaveTags.isNotEmpty) count += weaveTags.length;
    if (hasPriceFilter) count += 1;
    if (certifications.isNotEmpty) count += certifications.length;
    if (inStockOnly) count += 1;
    if (searchQuery.trim().isNotEmpty) count += 1;
    return count;
  }

  CatalogFilterCriteria copyWith({
    Set<String>? categorySlugs,
    Set<String>? weaveTags,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    Set<String>? certifications,
    bool? inStockOnly,
    String? searchQuery,
  }) {
    return CatalogFilterCriteria(
      categorySlugs: categorySlugs ?? this.categorySlugs,
      weaveTags: weaveTags ?? this.weaveTags,
      minPrice: clearMinPrice ? null : (minPrice ?? this.minPrice),
      maxPrice: clearMaxPrice ? null : (maxPrice ?? this.maxPrice),
      certifications: certifications ?? this.certifications,
      inStockOnly: inStockOnly ?? this.inStockOnly,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  CatalogFilterCriteria cleared({bool preserveSearch = false}) {
    return CatalogFilterCriteria(
      searchQuery: preserveSearch ? searchQuery : '',
    );
  }

  static String normSlug(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static String slugForCategory(CustomerCategory cat) {
    if (cat.slug.isNotEmpty) return cat.slug;
    return cat.name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
  }

  static bool matchesSingleCategorySlug(
    CustomerProduct product,
    String slug,
    List<CustomerCategory> categories,
  ) {
    final prodCatSlug = product.categorySlug != null
        ? normSlug(product.categorySlug!)
        : normSlug(product.categoryName);
    final normSelected = normSlug(slug);

    if (prodCatSlug == normSelected ||
        prodCatSlug.contains(normSelected) ||
        normSelected.contains(prodCatSlug)) {
      return true;
    }

    for (final cat in categories) {
      if (normSlug(cat.slug) == normSelected &&
          product.categoryId != null &&
          product.categoryId == cat.id) {
        return true;
      }
    }
    return false;
  }

  bool matches(CustomerProduct product, List<CustomerCategory> categories) {
    if (categorySlugs.isNotEmpty) {
      final matchesCat = categorySlugs.any(
        (slug) => matchesSingleCategorySlug(product, slug, categories),
      );
      if (!matchesCat) return false;
    }

    if (weaveTags.isNotEmpty && !_matchesAnyWeaveTag(product)) {
      return false;
    }

    if (minPrice != null && product.price < minPrice!) {
      return false;
    }
    if (maxPrice != null && product.price > maxPrice!) {
      return false;
    }

    if (certifications.isNotEmpty && !_matchesAllCertifications(product)) {
      return false;
    }

    if (inStockOnly && !product.inStock) {
      return false;
    }

    final query = searchQuery.trim().toLowerCase();
    if (query.isNotEmpty) {
      final matchesText =
          product.name.toLowerCase().contains(query) ||
          product.sku.toLowerCase().contains(query) ||
          product.categoryName.toLowerCase().contains(query) ||
          product.fabricComposition.toLowerCase().contains(query) ||
          (product.weaveType?.toLowerCase().contains(query) ?? false) ||
          (product.lotCode?.toLowerCase().contains(query) ?? false);
      if (!matchesText) return false;
    }

    return true;
  }

  bool _matchesAnyWeaveTag(CustomerProduct product) {
    final combined =
        '${product.name} ${product.weaveType ?? ''} ${product.fabricComposition} ${product.threadCount ?? ''} ${product.weightGrams?.round() ?? ''}'
            .toLowerCase();

    for (final tag in weaveTags) {
      final lower = tag.toLowerCase();
      if (combined.contains(lower)) return true;

      if (lower.contains('300') &&
          lower.contains('percale') &&
          (product.threadCount == 300 || combined.contains('percale'))) {
        return true;
      }
      if (lower.contains('220') &&
          lower.contains('mulmul') &&
          (product.threadCount == 220 ||
              combined.contains('mulmul') ||
              combined.contains('malmal'))) {
        return true;
      }
      if (lower.contains('khadi') && combined.contains('khadi')) {
        return true;
      }
      if (lower.contains('terry') &&
          (combined.contains('terry') ||
              (product.weightGrams != null && product.weightGrams! >= 500))) {
        return true;
      }
      if (lower.contains('flannel') &&
          (combined.contains('flannel') || combined.contains('brushed'))) {
        return true;
      }
    }
    return false;
  }

  bool _matchesAllCertifications(CustomerProduct product) {
    final combined =
        '${product.name} ${product.description} ${product.shortDescription ?? ''} ${product.fabricComposition} ${product.weaveType ?? ''}'
            .toLowerCase();
    final hasLot =
        product.lotCode != null && product.lotCode!.trim().isNotEmpty;

    for (final cert in certifications) {
      switch (cert) {
        case 'GOTS Certified Organic':
          if (!hasLot &&
              !combined.contains('gots') &&
              !combined.contains('organic')) {
            return false;
          }
          break;
        case 'Rain-Fed Surabhi Cotton':
          if (!combined.contains('surabhi') &&
              !combined.contains('rain-fed') &&
              !combined.contains('rain fed') &&
              !combined.contains('coimbatore') &&
              !combined.contains('pollachi')) {
            return false;
          }
          break;
        case 'Unbleached & Undyed':
          if (!combined.contains('unbleached') &&
              !combined.contains('undyed') &&
              !combined.contains('natural') &&
              !combined.contains('ecru') &&
              !combined.contains('raw')) {
            return false;
          }
          break;
        case 'Solar-Powered Loom':
          if (!combined.contains('solar') &&
              !combined.contains('handloom') &&
              !combined.contains('loom')) {
            return false;
          }
          break;
        default:
          if (!combined.contains(cert.toLowerCase())) return false;
      }
    }
    return true;
  }
}

/// Opens the right-anchored slide-over Filter & Refine drawer and returns the
/// updated [CatalogFilterCriteria] when applied, or `null` if dismissed.
Future<CatalogFilterCriteria?> showCustomerFilterDrawer({
  required BuildContext context,
  required CatalogFilterCriteria initialCriteria,
  required List<CustomerProduct> allProducts,
  required List<CustomerCategory> categories,
}) {
  return showGeneralDialog<CatalogFilterCriteria>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close filter drawer',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (dialogContext, _, _) => _ProductFilterDrawer(
      initialCriteria: initialCriteria,
      allProducts: allProducts,
      categories: categories,
    ),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1.0, 0),
          end: Offset.zero,
        ).animate(curved),
        child: FadeTransition(opacity: curved, child: child),
      );
    },
  );
}

class _ProductFilterDrawer extends StatefulWidget {
  final CatalogFilterCriteria initialCriteria;
  final List<CustomerProduct> allProducts;
  final List<CustomerCategory> categories;

  const _ProductFilterDrawer({
    required this.initialCriteria,
    required this.allProducts,
    required this.categories,
  });

  @override
  State<_ProductFilterDrawer> createState() => _ProductFilterDrawerState();
}

class _ProductFilterDrawerState extends State<_ProductFilterDrawer> {
  late CatalogFilterCriteria _draft;
  late final TextEditingController _minPriceController;
  late final TextEditingController _maxPriceController;

  @override
  void initState() {
    super.initState();
    _draft = widget.initialCriteria;
    _minPriceController = TextEditingController(
      text: _formatInputAmount(_draft.minPrice),
    );
    _maxPriceController = TextEditingController(
      text: _formatInputAmount(_draft.maxPrice),
    );
  }

  @override
  void dispose() {
    _minPriceController.dispose();
    _maxPriceController.dispose();
    super.dispose();
  }

  String _formatInputAmount(double? amount) {
    if (amount == null) return '';
    return amount.round().toString();
  }

  double? _parseAmount(String text) {
    final digits = text.replaceAll(RegExp(r'[^0-9.]'), '');
    if (digits.isEmpty) return null;
    return double.tryParse(digits);
  }

  List<String> _buildWeaveTags() {
    final Set<String> seenLower = {};
    final List<String> tags = [];

    void addTag(String raw) {
      final trimmed = raw.trim();
      if (trimmed.isEmpty ||
          trimmed.toLowerCase() == 'traditional handloom' ||
          trimmed.toLowerCase() == 'traditional handloom weave') {
        return;
      }
      if (seenLower.add(trimmed.toLowerCase())) {
        tags.add(trimmed);
      }
    }

    for (final defaultTag in kDefaultWeaveTags) {
      addTag(defaultTag);
    }
    for (final product in widget.allProducts) {
      if (product.weaveType != null) {
        addTag(product.weaveType!);
      }
    }
    return tags.take(8).toList();
  }

  void _selectPricePreset(double? minVal, double? maxVal) {
    final alreadySelected =
        _draft.minPrice == minVal && _draft.maxPrice == maxVal;
    setState(() {
      if (alreadySelected) {
        _draft = _draft.copyWith(clearMinPrice: true, clearMaxPrice: true);
        _minPriceController.clear();
        _maxPriceController.clear();
      } else {
        _draft = _draft.copyWith(
          minPrice: minVal,
          clearMinPrice: minVal == null,
          maxPrice: maxVal,
          clearMaxPrice: maxVal == null,
        );
        _minPriceController.text = _formatInputAmount(minVal);
        _maxPriceController.text = _formatInputAmount(maxVal);
      }
    });
  }

  void _clearAll() {
    setState(() {
      _draft = _draft.cleared(preserveSearch: true);
      _minPriceController.clear();
      _maxPriceController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    final drawerWidth = screenSize.width >= 440
        ? 390.0
        : screenSize.width * 0.92;
    final weaveOptions = _buildWeaveTags();
    final activeCount = _draft.drawerActiveCount;

    final isUnder2000 = _draft.minPrice == null && _draft.maxPrice == 2000;
    final isMidRange = _draft.minPrice == 2000 && _draft.maxPrice == 4500;
    final isAbove4500 = _draft.minPrice == 4500 && _draft.maxPrice == null;

    return Align(
      alignment: Alignment.centerRight,
      child: Material(
        color: AppColors.surface,
        elevation: 16,
        shadowColor: Colors.black.withValues(alpha: 0.25),
        child: SizedBox(
          width: drawerWidth,
          height: screenSize.height,
          child: SafeArea(
            left: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header Bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                    vertical: AppSpacing.md,
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.tune,
                        size: 18,
                        color: AppColors.deepCharcoal,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Text(
                        'Filter & Refine',
                        style: AppTypography.headlineSmall.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (activeCount > 0) ...[
                        const SizedBox(width: AppSpacing.sm),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warmCream,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$activeCount active',
                            style: AppTypography.captionSmall.copyWith(
                              color: AppColors.earthBrownDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: AppColors.borderSubtle),

                // Scrollable Body
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Category Section
                        _DrawerSectionTitle(title: 'Category'),
                        const SizedBox(height: AppSpacing.sm),
                        if (widget.categories.isEmpty)
                          Text(
                            'No active categories.',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          )
                        else
                          for (final cat in widget.categories)
                            Builder(
                              builder: (context) {
                                final slug =
                                    CatalogFilterCriteria.slugForCategory(cat);
                                final norm = CatalogFilterCriteria.normSlug(
                                  slug,
                                );
                                final selected = _draft.categorySlugs.any(
                                  (s) =>
                                      CatalogFilterCriteria.normSlug(s) == norm,
                                );
                                final count = widget.allProducts
                                    .where(
                                      (p) =>
                                          CatalogFilterCriteria.matchesSingleCategorySlug(
                                            p,
                                            slug,
                                            widget.categories,
                                          ),
                                    )
                                    .length;
                                return _DrawerCheckRow(
                                  label: cat.name,
                                  trailing: '$count',
                                  selected: selected,
                                  onTap: () {
                                    setState(() {
                                      final next = Set<String>.from(
                                        _draft.categorySlugs,
                                      );
                                      if (selected) {
                                        next.removeWhere(
                                          (s) =>
                                              CatalogFilterCriteria.normSlug(
                                                s,
                                              ) ==
                                              norm,
                                        );
                                      } else {
                                        next.add(slug);
                                      }
                                      _draft = _draft.copyWith(
                                        categorySlugs: next,
                                      );
                                    });
                                  },
                                );
                              },
                            ),
                        const Divider(
                          height: AppSpacing.xl,
                          color: AppColors.divider,
                        ),

                        // 2. Weave & Thread Count Section
                        _DrawerSectionTitle(title: 'Weave & Thread Count'),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs + 2,
                          runSpacing: AppSpacing.xs + 2,
                          children: weaveOptions.map((tag) {
                            final selected = _draft.weaveTags.contains(tag);
                            return _WeaveTagPill(
                              label: tag,
                              selected: selected,
                              onTap: () {
                                setState(() {
                                  final next = Set<String>.from(
                                    _draft.weaveTags,
                                  );
                                  if (selected) {
                                    next.remove(tag);
                                  } else {
                                    next.add(tag);
                                  }
                                  _draft = _draft.copyWith(weaveTags: next);
                                });
                              },
                            );
                          }).toList(),
                        ),
                        const Divider(
                          height: AppSpacing.xl,
                          color: AppColors.divider,
                        ),

                        // 3. Price Range Section
                        _DrawerSectionTitle(title: 'Price Range'),
                        const SizedBox(height: AppSpacing.sm),
                        Row(
                          children: [
                            Expanded(
                              child: _PriceInputField(
                                label: 'Min (₹)',
                                controller: _minPriceController,
                                hintText: '2000',
                                onChanged: (text) => setState(() {
                                  final val = _parseAmount(text);
                                  _draft = _draft.copyWith(
                                    minPrice: val,
                                    clearMinPrice: val == null,
                                  );
                                }),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.md),
                            Expanded(
                              child: _PriceInputField(
                                label: 'Max (₹)',
                                controller: _maxPriceController,
                                hintText: '4500',
                                onChanged: (text) => setState(() {
                                  final val = _parseAmount(text);
                                  _draft = _draft.copyWith(
                                    maxPrice: val,
                                    clearMaxPrice: val == null,
                                  );
                                }),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: AppSpacing.xs + 2,
                          runSpacing: AppSpacing.xs + 2,
                          children: [
                            _PricePresetChip(
                              label: 'Under ₹2,000',
                              selected: isUnder2000,
                              onTap: () => _selectPricePreset(null, 2000),
                            ),
                            _PricePresetChip(
                              label: '₹2,000 – ₹4,500',
                              selected: isMidRange,
                              onTap: () => _selectPricePreset(2000, 4500),
                            ),
                            _PricePresetChip(
                              label: 'Above ₹4,500',
                              selected: isAbove4500,
                              onTap: () => _selectPricePreset(4500, null),
                            ),
                          ],
                        ),
                        const Divider(
                          height: AppSpacing.xl,
                          color: AppColors.divider,
                        ),

                        // 4. Origin & Certification Section
                        _DrawerSectionTitle(title: 'Origin & Certification'),
                        const SizedBox(height: AppSpacing.sm),
                        for (final cert in kCertificationOptions)
                          _DrawerCheckRow(
                            label: cert,
                            selected: _draft.certifications.contains(cert),
                            onTap: () {
                              setState(() {
                                final next = Set<String>.from(
                                  _draft.certifications,
                                );
                                if (next.contains(cert)) {
                                  next.remove(cert);
                                } else {
                                  next.add(cert);
                                }
                                _draft = _draft.copyWith(certifications: next);
                              });
                            },
                          ),
                        const Divider(
                          height: AppSpacing.xl,
                          color: AppColors.divider,
                        ),

                        // 5. Availability Section
                        _DrawerSectionTitle(title: 'Availability'),
                        const SizedBox(height: AppSpacing.sm),
                        _DrawerCheckRow(
                          label: 'In Stock & Ready to Ship',
                          selected: _draft.inStockOnly,
                          onTap: () => setState(() {
                            _draft = _draft.copyWith(
                              inStockOnly: !_draft.inStockOnly,
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),

                // Sticky Bottom Footer Bar
                Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream.withValues(alpha: 0.45),
                    border: const Border(
                      top: BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: OutlinedButton(
                            onPressed: _clearAll,
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.deepCharcoal,
                              side: const BorderSide(color: AppColors.border),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.roundedMd,
                              ),
                            ),
                            child: Text(
                              'Clear All',
                              style: AppTypography.labelLarge.copyWith(
                                color: AppColors.deepCharcoal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: SizedBox(
                          height: 44,
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(context).pop(_draft),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.earthBrownDark,
                              foregroundColor: AppColors.cottonWhite,
                              elevation: 0,
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.roundedMd,
                              ),
                            ),
                            child: Text(
                              'Apply Filters ($activeCount)',
                              style: AppTypography.labelLarge.copyWith(
                                color: AppColors.cottonWhite,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerSectionTitle extends StatelessWidget {
  final String title;

  const _DrawerSectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTypography.titleMedium.copyWith(
        color: AppColors.deepCharcoal,
        fontWeight: FontWeight.w700,
      ),
    );
  }
}

class _DrawerCheckRow extends StatelessWidget {
  final String label;
  final String? trailing;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerCheckRow({
    required this.label,
    this.trailing,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Container(
              width: 17,
              height: 17,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.earthBrownDark : AppColors.surface,
                border: Border.all(
                  color: selected ? AppColors.earthBrownDark : AppColors.border,
                  width: selected ? 1.5 : 1.2,
                ),
              ),
              child: selected
                  ? const Icon(
                      Icons.check,
                      size: 11,
                      color: AppColors.cottonWhite,
                    )
                  : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: selected
                      ? AppColors.deepCharcoal
                      : AppColors.textSecondary,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Text(
                trailing!,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _WeaveTagPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _WeaveTagPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.earthBrownDark
              : AppColors.warmCream.withValues(alpha: 0.45),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.earthBrownDark : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: selected ? AppColors.cottonWhite : AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _PriceInputField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hintText;
  final ValueChanged<String> onChanged;

  const _PriceInputField({
    required this.label,
    required this.controller,
    required this.hintText,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          height: 40,
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppSpacing.roundedMd,
            border: Border.all(color: AppColors.border),
          ),
          alignment: Alignment.centerLeft,
          child: TextField(
            controller: controller,
            keyboardType: TextInputType.number,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            onChanged: onChanged,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w500,
            ),
            decoration: InputDecoration(
              prefixText: '₹',
              prefixStyle: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
              hintText: hintText,
              hintStyle: AppTypography.bodySmall.copyWith(
                color: AppColors.textTertiary,
              ),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 9,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PricePresetChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PricePresetChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.warmCream : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.earthBrownDark : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.captionSmall.copyWith(
            color: selected
                ? AppColors.earthBrownDark
                : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
