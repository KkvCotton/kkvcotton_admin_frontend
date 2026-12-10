import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/data/models/category_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/providers/category_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/providers/product_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'delete_product_dialog.dart';
import 'stock_adjustment_dialog.dart';

class ProductsView extends ConsumerStatefulWidget {
  const ProductsView({super.key});

  @override
  ConsumerState<ProductsView> createState() => _ProductsViewState();
}

class _ProductsViewState extends ConsumerState<ProductsView> {
  final Set<int> _selectedIds = {};
  bool _isBulkUpdating = false;
  int _filterResetCounter = 0;

  static final NumberFormat _inrInteger = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimal = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  String _formatInr(double amount) {
    if ((amount - amount.roundToDouble()).abs() < 0.005) {
      return _inrInteger.format(amount.round());
    }
    return _inrDecimal.format(amount);
  }

  String _buildProductSubtitle(ProductModel product) {
    final parts = <String>[];
    if (product.fabricInfo != null && product.fabricInfo!.trim().isNotEmpty) {
      parts.add(product.fabricInfo!.trim());
    } else if (product.material != null && product.material!.trim().isNotEmpty) {
      parts.add(product.material!.trim());
    }

    if (product.availableSizes != null &&
        product.availableSizes!.trim().isNotEmpty) {
      parts.add(product.availableSizes!.trim());
    } else if (product.availableColours != null &&
        product.availableColours!.trim().isNotEmpty) {
      parts.add(product.availableColours!.trim());
    } else if (product.variants.isNotEmpty) {
      parts.add('${product.variants.length} Variants');
    }

    return parts.join(' • ');
  }

  Future<void> _applyBulkStatus(String status) async {
    if (_selectedIds.isEmpty || _isBulkUpdating) return;
    setState(() => _isBulkUpdating = true);
    try {
      await ref
          .read(productRepositoryProvider)
          .updateBulkStatus(_selectedIds.toList(), status);
      if (mounted) {
        setState(() => _selectedIds.clear());
        ref.invalidate(productsListProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Updated selected products to $status'),
            backgroundColor: AppColors.deepCharcoal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isBulkUpdating = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final productsAsync = ref.watch(productsListProvider);
    final filter = ref.watch(productFilterProvider);
    final categoriesAsync = ref.watch(allCategoriesDropdownProvider);

    return AdminLayout(
      title: 'Product Management',
      subtitle:
          'Manage cotton SKUs, fabric specifications, pricing, variant options, and authoritative backend stock levels.',
      breadcrumbs: const ['KKV Cotton', 'Catalog', 'Products'],
      primaryAction: ElevatedButton.icon(
        onPressed: () => context.go('/admin/products/new'),
        icon: const Icon(Icons.add, size: 17),
        label: const Text('Add Product'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.earthBrownDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle: AppTypography.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: AppSpacing.roundedMd,
          ),
        ),
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildFilterCard(filter, categoriesAsync),
          const SizedBox(height: AppSpacing.md),
          productsAsync.when(
            loading: () => _buildTableShell(
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
                child: LoadingIndicator(
                  message: 'Loading catalog products from backend...',
                ),
              ),
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.invalidate(productsListProvider),
            ),
            data: (pagedData) => _buildProductsTableCard(
              context,
              filter,
              pagedData,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterCard(
    ProductFilterState filter,
    AsyncValue<List<CategoryModel>> categoriesAsync,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 820;

          final searchField = AppSearchField(
            key: ValueKey('product-search-$_filterResetCounter'),
            hint: 'Search by product name or SKU...',
            initialValue: filter.search,
            onSearch: (val) {
              setState(() => _selectedIds.clear());
              ref.read(productFilterProvider.notifier).state =
                  filter.copyWith(search: val, page: 0);
            },
          );

          final categoryDropdown = categoriesAsync.when(
            data: (cats) => AppDropdown<int?>(
              value: filter.categoryId,
              hint: 'All Categories',
              width: isWide ? 175 : null,
              isExpanded: true,
              items: [
                const DropdownMenuItem<int?>(
                  value: null,
                  child: Text('All Categories'),
                ),
                for (final c in cats)
                  DropdownMenuItem<int?>(
                    value: c.id,
                    child: Text(
                      c.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) {
                setState(() => _selectedIds.clear());
                ref.read(productFilterProvider.notifier).state = filter.copyWith(
                  categoryId: val,
                  clearCategory: val == null,
                  page: 0,
                );
              },
            ),
            loading: () => SizedBox(
              width: isWide ? 175 : double.infinity,
              height: 42,
            ),
            error: (_, _) => const SizedBox.shrink(),
          );

          final stockDropdown = AppDropdown<String?>(
            value: filter.stockFilter,
            hint: 'All Stock',
            width: isWide ? 155 : null,
            isExpanded: true,
            items: const [
              DropdownMenuItem<String?>(value: null, child: Text('All Stock')),
              DropdownMenuItem<String?>(
                value: 'IN_STOCK',
                child: Text('In Stock'),
              ),
              DropdownMenuItem<String?>(
                value: 'LOW_STOCK',
                child: Text('Low Stock'),
              ),
              DropdownMenuItem<String?>(
                value: 'OUT_OF_STOCK',
                child: Text('Out of Stock'),
              ),
            ],
            onChanged: (val) {
              setState(() => _selectedIds.clear());
              ref.read(productFilterProvider.notifier).state = filter.copyWith(
                stockFilter: val,
                clearStockFilter: val == null,
                page: 0,
              );
            },
          );

          final statusDropdown = AppDropdown<String?>(
            value: filter.status,
            hint: 'All Statuses',
            width: isWide ? 165 : null,
            isExpanded: true,
            items: const [
              DropdownMenuItem<String?>(
                value: null,
                child: Text('All Statuses'),
              ),
              DropdownMenuItem<String?>(value: 'ACTIVE', child: Text('Active')),
              DropdownMenuItem<String?>(value: 'DRAFT', child: Text('Draft')),
              DropdownMenuItem<String?>(
                value: 'INACTIVE',
                child: Text('Inactive'),
              ),
              DropdownMenuItem<String?>(
                value: 'OUT_OF_STOCK',
                child: Text('Out of Stock'),
              ),
              DropdownMenuItem<String?>(
                value: 'ARCHIVED',
                child: Text('Archived'),
              ),
            ],
            onChanged: (val) {
              setState(() => _selectedIds.clear());
              ref.read(productFilterProvider.notifier).state = filter.copyWith(
                status: val,
                clearStatus: val == null,
                page: 0,
              );
            },
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 12),
                categoryDropdown,
                const SizedBox(width: 12),
                stockDropdown,
                const SizedBox(width: 12),
                statusDropdown,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(width: 180, child: categoryDropdown),
                  SizedBox(width: 160, child: stockDropdown),
                  SizedBox(width: 170, child: statusDropdown),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTableShell({required Widget child}) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: child,
    );
  }

  Widget _buildProductsTableCard(
    BuildContext context,
    ProductFilterState filter,
    PagedResponse<ProductModel> pagedData,
  ) {
    final products = pagedData.content;
    final allVisibleSelected = products.isNotEmpty &&
        products.every((p) => _selectedIds.contains(p.id));

    return _buildTableShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_selectedIds.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                border: const Border(
                  bottom: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
              child: Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${_selectedIds.length} product(s) selected',
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed:
                            _isBulkUpdating ? null : () => _applyBulkStatus('ACTIVE'),
                        child: const Text('Set Active'),
                      ),
                      OutlinedButton(
                        onPressed:
                            _isBulkUpdating ? null : () => _applyBulkStatus('DRAFT'),
                        child: const Text('Set Draft'),
                      ),
                      OutlinedButton(
                        onPressed: _isBulkUpdating
                            ? null
                            : () => _applyBulkStatus('ARCHIVED'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.error,
                        ),
                        child: const Text('Archive'),
                      ),
                      TextButton(
                        onPressed: () => setState(() => _selectedIds.clear()),
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                ],
              ),
            ),

          if (products.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: const BoxDecoration(
                          color: AppColors.warmCream,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.inventory_2_outlined,
                          size: 26,
                          color: AppColors.earthBrown,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'No products found',
                        style: AppTypography.headlineSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepCharcoal,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your product catalog is empty or no SKUs match the active filters.\nCreate your first cotton textile product to publish to the storefront.',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 22),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () => context.go('/admin/products/new'),
                            icon: const Icon(Icons.add, size: 17),
                            label: const Text('Add First Product'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.earthBrownDark,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              textStyle: AppTypography.labelMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppSpacing.roundedMd,
                              ),
                            ),
                          ),
                          OutlinedButton(
                            onPressed: () {
                              setState(() {
                                _selectedIds.clear();
                                _filterResetCounter++;
                              });
                              ref.read(productFilterProvider.notifier).state =
                                  const ProductFilterState();
                            },
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.deepCharcoal,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 13,
                              ),
                              textStyle: AppTypography.labelMedium.copyWith(
                                fontWeight: FontWeight.w600,
                                color: AppColors.deepCharcoal,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: AppSpacing.roundedMd,
                              ),
                            ),
                            child: const Text('Reset Filters'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            )
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final tableWidth =
                    constraints.maxWidth > 940 ? constraints.maxWidth : 940.0;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: Table(
                      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                      columnWidths: const {
                        0: FixedColumnWidth(48),
                        1: FlexColumnWidth(3.0),
                        2: FlexColumnWidth(1.3),
                        3: FlexColumnWidth(1.3),
                        4: FlexColumnWidth(1.0),
                        5: FlexColumnWidth(1.0),
                        6: FlexColumnWidth(1.05),
                        7: FlexColumnWidth(1.05),
                        8: FixedColumnWidth(48),
                      },
                      border: const TableBorder(
                        horizontalInside: BorderSide(
                          color: AppColors.borderSubtle,
                          width: 1,
                        ),
                      ),
                      children: [
                        // Header Row
                        TableRow(
                          decoration: BoxDecoration(
                            color: AppColors.warmCream.withValues(alpha: 0.55),
                          ),
                          children: [
                            _headerCell(
                              Center(
                                child: _CircularCheckbox(
                                  checked: allVisibleSelected,
                                  onTap: () {
                                    setState(() {
                                      if (allVisibleSelected) {
                                        for (final p in products) {
                                          _selectedIds.remove(p.id);
                                        }
                                      } else {
                                        for (final p in products) {
                                          _selectedIds.add(p.id);
                                        }
                                      }
                                    });
                                  },
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            _headerCell(Text('Product', style: AppTypography.tableHeader)),
                            _headerCell(Text('SKU', style: AppTypography.tableHeader)),
                            _headerCell(Text('Category', style: AppTypography.tableHeader)),
                            _headerCell(
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text('Price', style: AppTypography.tableHeader),
                              ),
                            ),
                            _headerCell(
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text('Stock', style: AppTypography.tableHeader),
                              ),
                            ),
                            _headerCell(
                              Center(
                                child: Text('Status', style: AppTypography.tableHeader),
                              ),
                            ),
                            _headerCell(
                              Center(
                                child: Text('Featured', style: AppTypography.tableHeader),
                              ),
                            ),
                            _headerCell(const SizedBox.shrink(), padding: EdgeInsets.zero),
                          ],
                        ),

                        // Data Rows
                        for (final product in products)
                          _buildProductTableRow(context, product),
                      ],
                    ),
                  ),
                );
              },
            ),

            // Pagination Footer
            const Divider(height: 1, color: AppColors.borderSubtle),
            _buildPaginationFooter(filter, pagedData),
          ],
        ],
      ),
    );
  }

  Widget _headerCell(
    Widget child, {
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  }) {
    return Padding(padding: padding, child: child);
  }

  TableRow _buildProductTableRow(BuildContext context, ProductModel product) {
    final isSelected = _selectedIds.contains(product.id);
    final subtitle = _buildProductSubtitle(product);
    final hasDiscount =
        product.discountPrice != null && product.discountPrice! < product.price;

    return TableRow(
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.warmCream.withValues(alpha: 0.35)
            : AppColors.surfaceCard,
      ),
      children: [
        // 1. Checkbox
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Center(
            child: _CircularCheckbox(
              checked: isSelected,
              onTap: () {
                setState(() {
                  if (isSelected) {
                    _selectedIds.remove(product.id);
                  } else {
                    _selectedIds.add(product.id);
                  }
                });
              },
            ),
          ),
        ),

        // 2. Product thumbnail + name + specs subtitle
        InkWell(
          onTap: () => context.go('/admin/products/${product.id}/edit'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: AppSpacing.roundedMd,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: AppSpacing.roundedMd,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: product.primaryImageUrl.isNotEmpty
                        ? Image.network(
                            product.primaryImageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.inventory_2_outlined,
                              size: 20,
                              color: AppColors.textTertiary,
                            ),
                          )
                        : const Icon(
                            Icons.inventory_2_outlined,
                            size: 20,
                            color: AppColors.earthBrown,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        product.name,
                        style: AppTypography.tableCellBold.copyWith(
                          color: AppColors.deepCharcoal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // 3. SKU
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Text(
            product.sku,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),

        // 4. Category
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Text(
            product.categoryName ?? '—',
            style: AppTypography.tableCellSecondary,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        // 5. Price
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _formatInr(hasDiscount ? product.discountPrice! : product.price),
                style: AppTypography.tableCellBold.copyWith(
                  color: AppColors.deepCharcoal,
                ),
              ),
              if (hasDiscount)
                Text(
                  _formatInr(product.price),
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textTertiary,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
        ),

        // 6. Stock (tap to open Restock page)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Align(
            alignment: Alignment.centerRight,
            child: InkWell(
              onTap: () => context.go('/admin/products/${product.id}/restock'),
              borderRadius: AppSpacing.roundedFull,
              child: _buildStockCell(product),
            ),
          ),
        ),

        // 7. Status
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Center(child: _buildStatusPill(product.status)),
        ),

        // 8. Featured
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Center(child: _buildFeaturedCell(product.featured)),
        ),

        // 9. Actions Menu
        Center(
          child: PopupMenuButton<String>(
            icon: const Icon(
              Icons.more_vert,
              size: 18,
              color: AppColors.textSecondary,
            ),
            tooltip: 'Actions',
            onSelected: (value) async {
              if (value == 'edit') {
                context.go('/admin/products/${product.id}/edit');
              } else if (value == 'restock') {
                context.go('/admin/products/${product.id}/restock');
              } else if (value == 'stock') {
                await _openStockAdjustment(context, product);
              } else if (value == 'delete') {
                await _confirmDeleteProduct(context, product);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 16),
                    SizedBox(width: 8),
                    Text('Edit Product'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'restock',
                child: Row(
                  children: [
                    Icon(Icons.add_box_outlined, size: 16),
                    SizedBox(width: 8),
                    Text('Restock Inventory'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'stock',
                child: Row(
                  children: [
                    Icon(Icons.tune_rounded, size: 16),
                    SizedBox(width: 8),
                    Text('Quick Adjust Stock'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline, size: 16, color: AppColors.error),
                    SizedBox(width: 8),
                    Text('Delete / Archive', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStockCell(ProductModel product) {
    if (product.isOutOfStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.errorLight,
          borderRadius: AppSpacing.roundedFull,
        ),
        child: Text(
          'Out of stock',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.error,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    if (product.isLowStock) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.errorLight,
          borderRadius: AppSpacing.roundedFull,
        ),
        child: Text(
          '${product.stockQuantity} left',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.error,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Text(
        '${product.stockQuantity}',
        style: AppTypography.tableCellBold.copyWith(
          color: AppColors.deepCharcoal,
        ),
      ),
    );
  }

  Widget _buildStatusPill(String rawStatus) {
    final normalized = rawStatus.toUpperCase();
    switch (normalized) {
      case 'ACTIVE':
        return const _SimplePill(
          label: 'Active',
          bgColor: AppColors.successLight,
          textColor: AppColors.success,
        );
      case 'DRAFT':
        return const _SimplePill(
          label: 'Draft',
          bgColor: AppColors.warningLight,
          textColor: AppColors.warningDark,
        );
      case 'OUT_OF_STOCK':
        return const _SimplePill(
          label: 'Out of Stock',
          bgColor: AppColors.errorLight,
          textColor: AppColors.error,
        );
      case 'ARCHIVED':
        return const _SimplePill(
          label: 'Archived',
          bgColor: AppColors.surfaceVariant,
          textColor: AppColors.textSecondary,
        );
      default:
        return const _SimplePill(
          label: 'Inactive',
          bgColor: AppColors.surfaceVariant,
          textColor: AppColors.textSecondary,
        );
    }
  }

  Widget _buildFeaturedCell(bool isFeatured) {
    if (isFeatured) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: AppSpacing.roundedFull,
          border: Border.all(color: AppColors.naturalBeige.withValues(alpha: 0.7)),
        ),
        child: Text(
          'Featured',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.earthBrown,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }
    return Text(
      'Standard',
      style: AppTypography.bodySmall.copyWith(
        color: AppColors.textSecondary,
      ),
    );
  }

  Widget _buildPaginationFooter(
    ProductFilterState filter,
    PagedResponse<ProductModel> pagedData,
  ) {
    final totalElements = pagedData.totalElements;
    final currentPage = pagedData.page;
    final pageSize = pagedData.size > 0 ? pagedData.size : filter.size;
    final totalPages = pagedData.totalPages > 0 ? pagedData.totalPages : 1;

    final startItem = totalElements == 0 ? 0 : (currentPage * pageSize) + 1;
    final endItem = ((currentPage + 1) * pageSize) > totalElements
        ? totalElements
        : ((currentPage + 1) * pageSize);

    final canPrev = currentPage > 0;
    final canNext = currentPage < totalPages - 1;

    int startPage = (currentPage - 1).clamp(0, totalPages - 1);
    int endPage = (startPage + 2).clamp(0, totalPages - 1);
    if (endPage - startPage < 2) {
      startPage = (endPage - 2).clamp(0, totalPages - 1);
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            totalElements == 0
                ? 'Showing 0 products'
                : 'Showing $startItem–$endItem of $totalElements products',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PaginationTextButton(
                label: 'Previous',
                enabled: canPrev,
                onTap: () {
                  setState(() => _selectedIds.clear());
                  ref.read(productFilterProvider.notifier).state =
                      filter.copyWith(page: currentPage - 1);
                },
              ),
              const SizedBox(width: 6),
              for (int p = startPage; p <= endPage; p++) ...[
                _PaginationNumberButton(
                  pageNumber: p + 1,
                  selected: p == currentPage,
                  onTap: () {
                    setState(() => _selectedIds.clear());
                    ref.read(productFilterProvider.notifier).state =
                        filter.copyWith(page: p);
                  },
                ),
                const SizedBox(width: 4),
              ],
              const SizedBox(width: 2),
              _PaginationTextButton(
                label: 'Next',
                enabled: canNext,
                onTap: () {
                  setState(() => _selectedIds.clear());
                  ref.read(productFilterProvider.notifier).state =
                      filter.copyWith(page: currentPage + 1);
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openStockAdjustment(
    BuildContext context,
    ProductModel product,
  ) async {
    final adjusted = await StockAdjustmentDialog.show(
      context,
      product: product,
      onAdjust: (change, reason) async {
        final repo = ref.read(productRepositoryProvider);
        await repo.adjustInventory(
          product.id,
          quantityChange: change,
          reason: reason,
        );
      },
    );
    if (adjusted == true) {
      ref.invalidate(productsListProvider);
    }
  }

  Future<void> _confirmDeleteProduct(
    BuildContext context,
    ProductModel product,
  ) async {
    final action = await DeleteProductDialog.show(
      context,
      productName: product.name,
      sku: product.sku,
      categoryName: product.categoryName,
      primaryImageUrl: product.primaryImageUrl,
      fetchDependencies: () => ref
          .read(productRepositoryProvider)
          .getProductDependencies(product.id),
    );

    if (action == null || !context.mounted) return;

    try {
      final repo = ref.read(productRepositoryProvider);
      if (action == DeleteProductAction.archive) {
        await repo.deleteProduct(product.id);
      } else {
        await repo.permanentlyDeleteProduct(product.id);
      }
      if (mounted) {
        setState(() => _selectedIds.remove(product.id));
        ref.invalidate(productsListProvider);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text(e.toString())),
        );
      }
    }
  }
}

class _CircularCheckbox extends StatelessWidget {
  final bool checked;
  final VoidCallback onTap;

  const _CircularCheckbox({
    required this.checked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedFull,
      child: Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: checked ? AppColors.earthBrownDark : AppColors.surface,
          border: Border.all(
            color: checked ? AppColors.earthBrownDark : AppColors.border,
            width: 1.4,
          ),
        ),
        child: checked
            ? const Icon(Icons.check, size: 12, color: Colors.white)
            : null,
      ),
    );
  }
}

class _SimplePill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _SimplePill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _PaginationTextButton extends StatelessWidget {
  final String label;
  final bool enabled;
  final VoidCallback onTap;

  const _PaginationTextButton({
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
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: enabled ? AppColors.surface : AppColors.warmCream.withValues(alpha: 0.4),
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color: enabled ? AppColors.border : AppColors.borderSubtle,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: enabled ? AppColors.deepCharcoal : AppColors.textDisabled,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _PaginationNumberButton extends StatelessWidget {
  final int pageNumber;
  final bool selected;
  final VoidCallback onTap;

  const _PaginationNumberButton({
    required this.pageNumber,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: selected ? null : onTap,
      borderRadius: AppSpacing.roundedMd,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: selected ? AppColors.earthBrownDark : AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color: selected ? AppColors.earthBrownDark : AppColors.border,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          '$pageNumber',
          style: AppTypography.bodySmall.copyWith(
            color: selected ? Colors.white : AppColors.deepCharcoal,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
