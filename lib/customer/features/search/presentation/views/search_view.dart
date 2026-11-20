import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_product_card.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';

class SearchView extends ConsumerStatefulWidget {
  final String? initialQuery;

  const SearchView({super.key, this.initialQuery});

  @override
  ConsumerState<SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends ConsumerState<SearchView> {
  late final TextEditingController _controller;
  String _query = '';

  final List<String> _popularSuggestions = [
    'Chettinad Cotton',
    'Handloom Sarees',
    'Pure Cotton Dhoti',
    'Traditional Weave',
    'Organic Linen',
    'Temple Border Saree',
  ];

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery ?? '';
    _controller = TextEditingController(text: _query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onSearch(String term) {
    setState(() {
      _query = term.trim();
      _controller.text = term.trim();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final colCount = ResponsiveLayout.getGridColumnCount(context);

    final params = ProductFilterParams(
      search: _query.isNotEmpty ? _query : null,
      size: 24,
    );
    final resultsAsync = ref.watch(customerProductsProvider(params));

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar Input
            Container(
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: TextField(
                controller: _controller,
                autofocus: _query.isEmpty,
                onSubmitted: _onSearch,
                decoration: InputDecoration(
                  hintText: 'Search for sarees, dhotis, pure cotton fabrics...',
                  hintStyle: AppTypography.bodyMedium.copyWith(color: AppColors.textTertiary),
                  prefixIcon: const Icon(Icons.search, color: AppColors.earthBrown),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear, size: 20),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // Popular Suggestions Chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  'Popular: ',
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textTertiary,
                  ),
                ),
                ..._popularSuggestions.map(
                  (suggestion) => InkWell(
                    onTap: () => _onSearch(suggestion),
                    borderRadius: AppDimensions.borderRadiusSmall,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.warmCream.withValues(alpha: 0.6),
                        borderRadius: AppDimensions.borderRadiusSmall,
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        suggestion,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.deepCharcoal,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Results Header
            if (_query.isNotEmpty)
              Text(
                'Search Results for "$_query"',
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),

            const SizedBox(height: 20),

            // Results Grid
            resultsAsync.when(
              data: (products) {
                if (products.isEmpty) {
                  return Container(
                    height: 300,
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.search_off, size: 48, color: AppColors.textTertiary),
                        const SizedBox(height: 12),
                        Text(
                          'No pure cotton products found for "$_query"',
                          style: AppTypography.titleMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Try searching for "Chettinad", "Saree", or "Dhoti"',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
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
                height: 300,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.earthBrown),
                ),
              ),
              error: (err, _) => Container(
                height: 200,
                alignment: Alignment.center,
                child: const Text('Search query failed. Please check network connection.'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
