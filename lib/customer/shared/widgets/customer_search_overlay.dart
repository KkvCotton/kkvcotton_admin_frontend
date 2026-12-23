import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/presentation/providers/home_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

/// Opens a top-anchored global storefront search overlay with recent searches,
/// live product matching, category shortcuts, and Lot ID traceability lookup.
Future<void> showCustomerSearchOverlay(
  BuildContext context, {
  String? initialQuery,
}) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss search overlay',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, _) => CustomerSearchOverlay(
      parentContext: context,
      initialQuery: initialQuery,
    ),
    transitionBuilder: (_, animation, _, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, -0.04),
            end: Offset.zero,
          ).animate(curved),
          child: child,
        ),
      );
    },
  );
}

class CustomerSearchOverlay extends ConsumerStatefulWidget {
  final BuildContext parentContext;
  final String? initialQuery;

  const CustomerSearchOverlay({
    super.key,
    required this.parentContext,
    this.initialQuery,
  });

  @override
  ConsumerState<CustomerSearchOverlay> createState() =>
      _CustomerSearchOverlayState();
}

class _CustomerSearchOverlayState extends ConsumerState<CustomerSearchOverlay> {
  late final TextEditingController _controller;
  late List<String> _recentSearches;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery?.trim() ?? '';
    _controller = TextEditingController(text: _query);
    _recentSearches = ref.read(customerStorageProvider).getRecentSearches();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _looksLikeLotQuery(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return false;
    return RegExp(r'^(lot\s*#?\s*-?\s*\d+|#?lot[-_\s]*[a-z0-9-]+)',
            caseSensitive: false)
        .hasMatch(trimmed);
  }

  String _extractLotCode(String raw) {
    var cleaned = raw.trim();
    cleaned = cleaned.replaceFirst(RegExp(r'^lot\s*#\s*', caseSensitive: false), '');
    cleaned = cleaned.replaceFirst(RegExp(r'^#'), '');
    return cleaned.trim().toUpperCase();
  }

  Future<void> _saveSearchTerm(String term) async {
    final trimmed = term.trim();
    if (trimmed.isEmpty) return;
    final storage = ref.read(customerStorageProvider);
    await storage.addRecentSearch(trimmed);
    if (mounted) {
      setState(() => _recentSearches = storage.getRecentSearches());
    }
  }

  Future<void> _clearRecentSearches() async {
    final storage = ref.read(customerStorageProvider);
    await storage.clearRecentSearches();
    if (mounted) {
      setState(() => _recentSearches = const []);
    }
  }

  void _closeAndNavigate(String route, {bool push = false}) {
    Navigator.of(context).pop();
    if (!widget.parentContext.mounted) return;
    if (push) {
      widget.parentContext.push(route);
    } else {
      widget.parentContext.go(route);
    }
  }

  Future<void> _submitSearch([String? overrideQuery]) async {
    final raw = (overrideQuery ?? _controller.text).trim();
    if (raw.isEmpty) {
      _closeAndNavigate('/products');
      return;
    }

    if (_looksLikeLotQuery(raw)) {
      final lotCode = _extractLotCode(raw);
      await _saveSearchTerm('Lot #$lotCode');
      if (!mounted) return;
      _closeAndNavigate(
        '/traceability?q=${Uri.encodeComponent(lotCode)}',
      );
      return;
    }

    await _saveSearchTerm(raw);
    if (!mounted) return;
    _closeAndNavigate('/products?search=${Uri.encodeComponent(raw)}');
  }

  bool _matchesQuery(CustomerProduct product, String q) {
    if (q.isEmpty) return true;
    final needle = q.toLowerCase();
    return product.name.toLowerCase().contains(needle) ||
        product.sku.toLowerCase().contains(needle) ||
        product.categoryName.toLowerCase().contains(needle) ||
        product.fabricComposition.toLowerCase().contains(needle) ||
        (product.weaveType?.toLowerCase().contains(needle) ?? false) ||
        (product.lotCode?.toLowerCase().contains(needle) ?? false);
  }

  String _formatSpecMeta(CustomerProduct product) {
    final shortCat = product.categoryName.split('&').first.trim();
    if (product.weightGrams != null && product.weightGrams! >= 300) {
      return '$shortCat · ${product.weightGrams!.round()} GSM';
    }
    if (product.threadCount != null && product.threadCount! > 0) {
      return '$shortCat · ${product.threadCount} TC';
    }
    final weave = product.weaveType?.trim();
    if (weave != null && weave.isNotEmpty) {
      return '$shortCat · $weave';
    }
    return shortCat;
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync =
        ref.watch(customerProductsProvider(const ProductFilterParams(size: 60)));
    final categoriesAsync = ref.watch(categoryTreeProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isWide = screenWidth >= 840;
    final isMobile = ResponsiveLayout.isMobile(context);

    final allProducts = productsAsync.valueOrNull ?? const <CustomerProduct>[];
    final matchedProducts = allProducts
        .where((product) => _matchesQuery(product, _query.trim()))
        .toList();
    final previewProducts = matchedProducts.take(3).toList();

    final categories = (categoriesAsync.valueOrNull ?? const <CustomerCategory>[])
        .where((c) => c.active)
        .take(3)
        .toList();

    return Align(
      alignment: Alignment.topCenter,
      child: Material(
        color: AppColors.cottonWhite,
        elevation: 14,
        shadowColor: Colors.black.withValues(alpha: 0.2),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(AppSpacing.radiusLg),
          bottomRight: Radius.circular(AppSpacing.radiusLg),
        ),
        child: SafeArea(
          bottom: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: screenHeight * 0.85),
            child: SingleChildScrollView(
              child: ResponsiveContainer(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
                  vertical: AppSpacing.lg,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildSearchBarRow(isMobile),
                    const SizedBox(height: AppSpacing.md),
                    const Divider(height: 1, color: AppColors.borderSubtle),
                    const SizedBox(height: AppSpacing.lg),
                    if (isWide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 40,
                            child: _buildLeftShortcuts(categories),
                          ),
                          const SizedBox(width: AppSpacing.xl),
                          Expanded(
                            flex: 60,
                            child: _buildMatchingProductsPanel(
                              productsAsync: productsAsync,
                              matchedProducts: matchedProducts,
                              previewProducts: previewProducts,
                            ),
                          ),
                        ],
                      )
                    else ...[
                      _buildMatchingProductsPanel(
                        productsAsync: productsAsync,
                        matchedProducts: matchedProducts,
                        previewProducts: previewProducts,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _buildLeftShortcuts(categories),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSearchBarRow(bool isMobile) {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.35),
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.border),
            ),
            child: TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: (val) => setState(() => _query = val),
              onSubmitted: (_) => _submitSearch(),
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w500,
              ),
              decoration: InputDecoration(
                hintText: 'Search cotton weaves, categories, or Lot ID (e.g. LOT-204)...',
                hintStyle: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textTertiary,
                ),
                prefixIcon: const Icon(
                  Icons.search,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(
                          Icons.close,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        tooltip: 'Clear search',
                        onPressed: () {
                          _controller.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          height: 46,
          child: ElevatedButton(
            onPressed: () => _submitSearch(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.earthBrownDark,
              foregroundColor: AppColors.cottonWhite,
              elevation: 0,
              padding: EdgeInsets.symmetric(
                horizontal: isMobile ? AppSpacing.md : AppSpacing.lg,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedMd,
              ),
            ),
            child: Text(
              'Search',
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.cottonWhite,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.deepCharcoal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.sm,
            ),
          ),
          child: Text(
            'Cancel',
            style: AppTypography.labelLarge.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLeftShortcuts(List<CustomerCategory> categories) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'RECENT SEARCHES',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
            if (_recentSearches.isNotEmpty)
              InkWell(
                onTap: _clearRecentSearches,
                borderRadius: AppSpacing.roundedSm,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  child: Text(
                    'Clear',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_recentSearches.isEmpty)
          Text(
            'Recent weaves, products, and Lot IDs will appear here.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textTertiary,
            ),
          )
        else
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: _recentSearches.map((term) {
              final isLot = _looksLikeLotQuery(term);
              return _OverlayPillChip(
                label: term,
                leadingIcon: isLot ? Icons.qr_code_2 : Icons.history,
                onTap: () {
                  if (isLot) {
                    final lotCode = _extractLotCode(term);
                    _closeAndNavigate(
                      '/traceability?q=${Uri.encodeComponent(lotCode)}',
                    );
                  } else {
                    _controller.value = TextEditingValue(
                      text: term,
                      selection: TextSelection.collapsed(offset: term.length),
                    );
                    setState(() => _query = term);
                  }
                },
              );
            }).toList(),
          ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'BROWSE CATEGORIES',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            for (final cat in categories)
              _OverlayPillChip(
                label: cat.name,
                trailingIcon: Icons.arrow_forward,
                onTap: () {
                  final slug = cat.slug.isNotEmpty
                      ? cat.slug
                      : cat.name
                          .toLowerCase()
                          .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
                          .replaceAll(RegExp(r'^-+|-+$'), '');
                  _closeAndNavigate('/categories/$slug', push: true);
                },
              ),
            _OverlayPillChip(
              label: 'Cotton Passports',
              trailingIcon: Icons.arrow_forward,
              onTap: () => _closeAndNavigate('/traceability'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMatchingProductsPanel({
    required AsyncValue<List<CustomerProduct>> productsAsync,
    required List<CustomerProduct> matchedProducts,
    required List<CustomerProduct> previewProducts,
  }) {
    final trimmedQuery = _query.trim();
    final headerTitle = trimmedQuery.isNotEmpty
        ? 'MATCHING PRODUCTS (${previewProducts.length})'
        : 'FEATURED PRODUCTS (${previewProducts.length})';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              headerTitle,
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
            if (matchedProducts.isNotEmpty)
              InkWell(
                onTap: () async {
                  if (trimmedQuery.isNotEmpty) {
                    await _saveSearchTerm(trimmedQuery);
                  }
                  if (!mounted) return;
                  final target = trimmedQuery.isNotEmpty
                      ? '/products?search=${Uri.encodeComponent(trimmedQuery)}'
                      : '/products';
                  _closeAndNavigate(target);
                },
                borderRadius: AppSpacing.roundedSm,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: 2,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View all ${matchedProducts.length} results',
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
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppSpacing.roundedLg,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: productsAsync.when(
            loading: () => const SizedBox(
              height: 160,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.earthBrown),
              ),
            ),
            error: (_, _) => Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Text(
                'Unable to load catalog suggestions right now.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            data: (_) {
              if (previewProducts.isEmpty) {
                final isLot = _looksLikeLotQuery(trimmedQuery);
                return Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        trimmedQuery.isNotEmpty
                            ? 'No products matched "$trimmedQuery".'
                            : 'No active products available right now.',
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        isLot
                            ? 'Check farm-to-loom origin directly on the QR Cotton Passport.'
                            : 'Try another weave keyword, or explore all cotton categories.',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          if (isLot)
                            ElevatedButton(
                              onPressed: () => _submitSearch(trimmedQuery),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.earthBrownDark,
                                foregroundColor: AppColors.cottonWhite,
                                elevation: 0,
                              ),
                              child: Text(
                                'Trace Lot #${_extractLotCode(trimmedQuery)}',
                              ),
                            )
                          else
                            OutlinedButton(
                              onPressed: () => _closeAndNavigate('/products'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.deepCharcoal,
                                side: const BorderSide(color: AppColors.border),
                              ),
                              child: const Text('Browse All Products'),
                            ),
                        ],
                      ),
                    ],
                  ),
                );
              }

              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < previewProducts.length; i++) ...[
                    _MatchingProductTile(
                      product: previewProducts[i],
                      specMeta: _formatSpecMeta(previewProducts[i]),
                      onTap: () async {
                        final product = previewProducts[i];
                        if (trimmedQuery.isNotEmpty) {
                          await _saveSearchTerm(trimmedQuery);
                        } else {
                          await _saveSearchTerm(product.name);
                        }
                        if (!mounted) return;
                        _closeAndNavigate(
                          '/products/${product.slug}',
                          push: true,
                        );
                      },
                    ),
                    if (i < previewProducts.length - 1)
                      const Divider(height: 1, color: AppColors.divider),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _OverlayPillChip extends StatelessWidget {
  final String label;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final VoidCallback onTap;

  const _OverlayPillChip({
    required this.label,
    this.leadingIcon,
    this.trailingIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedXl,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: trailingIcon != null ? AppSpacing.md : 12,
          vertical: trailingIcon != null ? 9 : 7,
        ),
        decoration: BoxDecoration(
          color: AppColors.warmCream.withValues(alpha: 0.45),
          borderRadius: trailingIcon != null
              ? AppSpacing.roundedXl
              : BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (leadingIcon != null) ...[
              Icon(
                leadingIcon,
                size: 14,
                color: AppColors.textSecondary,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (trailingIcon != null) ...[
              const SizedBox(width: AppSpacing.sm),
              Icon(
                trailingIcon,
                size: 14,
                color: AppColors.textSecondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MatchingProductTile extends StatelessWidget {
  final CustomerProduct product;
  final String specMeta;
  final VoidCallback onTap;

  const _MatchingProductTile({
    required this.product,
    required this.specMeta,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasLot =
        product.lotCode != null && product.lotCode!.trim().isNotEmpty;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm + 2,
        ),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: AppSpacing.roundedMd,
              ),
              clipBehavior: Clip.antiAlias,
              child: product.primaryImageUrl.isNotEmpty
                  ? Image.network(
                      AppConfig.resolveMediaUrl(product.primaryImageUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(
                        Icons.spa_outlined,
                        size: 20,
                        color: AppColors.earthBrown,
                      ),
                    )
                  : const Icon(
                      Icons.spa_outlined,
                      size: 20,
                      color: AppColors.earthBrown,
                    ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: 4,
                    children: [
                      Text(
                        specMeta,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      if (hasLot)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            product.lotCode!.trim().toUpperCase(),
                            style: AppTypography.captionSmall.copyWith(
                              color: AppColors.success,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Text(
              CurrencyFormatter.format(product.price),
              style: AppTypography.titleMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
