import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/providers/category_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/providers/product_provider.dart';
import 'stock_adjustment_dialog.dart';

class ProductsView extends ConsumerWidget {
  const ProductsView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final productsAsync = ref.watch(productsListProvider);
    final filter = ref.watch(productFilterProvider);
    final categoriesAsync = ref.watch(allCategoriesDropdownProvider);

    return AdminLayout(
      title: 'Product & Inventory Management',
      subtitle: 'Manage pure cotton catalogue, pricing tiers, SKUs, and authoritative warehouse stocks',
      breadcrumbs: const ['KKV Cotton', 'Catalog', 'Products'],
      primaryAction: AppButton(
        text: 'Add Product',
        icon: Icons.add,
        onPressed: () => context.go('/admin/products/new'),
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: productsAsync.when(
        loading: () => AppDataTable<ProductModel>(
          columnWidths: const {
            0: FlexColumnWidth(2.8),
            1: IntrinsicColumnWidth(),
            2: FlexColumnWidth(1.8),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
            6: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: const [],
          isLoading: true,
          tableTitle: 'Catalogue Products',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(productsListProvider),
        ),
        data: (pagedData) => AppDataTable<ProductModel>(
          tableTitle: 'Catalogue Products',
          searchWidget: AppSearchField(
            hint: 'Search by SKU or product name...',
            initialValue: filter.search,
            width: 280,
            onSearch: (val) {
              ref.read(productFilterProvider.notifier).state = filter.copyWith(search: val, page: 0);
            },
          ),
          filterWidget: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Category filter dropdown
              categoriesAsync.when(
                data: (cats) => AppDropdown<int?>(
                  value: filter.categoryId,
                  hint: 'All Categories',
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All Categories')),
                    for (final c in cats) DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (val) {
                    ref.read(productFilterProvider.notifier).state = filter.copyWith(categoryId: val, page: 0);
                  },
                ),
                loading: () => const SizedBox(),
                error: (context, error) => const SizedBox(),
              ),
              const SizedBox(width: AppSpacing.sm),
              // Status filter dropdown
              AppDropdown<String?>(
                value: filter.status,
                hint: 'All Statuses',
                items: const [
                  DropdownMenuItem(value: null, child: Text('All Statuses')),
                  DropdownMenuItem(value: 'ACTIVE', child: Text('Active Only')),
                  DropdownMenuItem(value: 'INACTIVE', child: Text('Inactive Only')),
                  DropdownMenuItem(value: 'OUT_OF_STOCK', child: Text('Out of Stock')),
                ],
                onChanged: (val) {
                  ref.read(productFilterProvider.notifier).state = filter.copyWith(status: val, page: 0);
                },
              ),
            ],
          ),
          columnWidths: const {
            0: FlexColumnWidth(2.8),
            1: IntrinsicColumnWidth(),
            2: FlexColumnWidth(1.8),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
            6: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: [
            for (final prod in pagedData.content)
              _buildRow(context, ref, prod),
          ],
          currentPage: pagedData.page,
          totalPages: pagedData.totalPages,
          totalElements: pagedData.totalElements,
          pageSize: pagedData.size,
          onPageChanged: (newPage) {
            ref.read(productFilterProvider.notifier).state = filter.copyWith(page: newPage);
          },
          emptyTitle: 'No Products Found',
          emptyMessage: 'No products currently match your search or filter criteria in the database.',
          emptyActionLabel: 'Add Product',
          onEmptyAction: () => context.go('/admin/products/new'),
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('Product')),
      DataColumn(label: Text('SKU')),
      DataColumn(label: Text('Category')),
      DataColumn(label: Text('Price')),
      DataColumn(label: Text('Stock Level')),
      DataColumn(label: Text('Status')),
      DataColumn(label: Text('Actions')),
    ];
  }

  DataRow _buildRow(BuildContext context, WidgetRef ref, ProductModel product) {
    return DataRow(
      cells: [
        // Image & Name
        DataCell(
          Row(
            children: [
              ClipRRect(
                borderRadius: AppSpacing.roundedSm,
                child: Container(
                  width: 44,
                  height: 44,
                  color: AppColors.warmCream,
                  child: product.primaryImageUrl.isNotEmpty
                      ? Image.network(
                          product.primaryImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.broken_image_outlined,
                            size: 20,
                            color: AppColors.textTertiary,
                          ),
                        )
                      : const Icon(Icons.inventory_2_outlined, color: AppColors.earthBrown, size: 22),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tooltip(
                      message: product.name,
                      child: Text(
                        product.name,
                        style: AppTypography.tableCellBold,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (product.material != null)
                      Text(
                        product.material!,
                        style: AppTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // SKU
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedSm,
              border: Border.all(color: AppColors.border),
            ),
            child: Text(product.sku, style: AppTypography.codeSmall.copyWith(fontWeight: FontWeight.bold)),
          ),
        ),

        // Category
        DataCell(
          Text(product.categoryName ?? '—', style: AppTypography.tableCellSecondary),
        ),

        // Price & Discount Price
        DataCell(
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                CurrencyFormatter.format(product.discountPrice ?? product.price),
                style: AppTypography.tableCellBold,
              ),
              if (product.discountPrice != null)
                Text(
                  CurrencyFormatter.format(product.price),
                  style: AppTypography.caption.copyWith(
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
            ],
          ),
        ),

        // Stock Level Indicator
        DataCell(
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: product.isOutOfStock
                      ? AppColors.error
                      : product.isLowStock
                          ? AppColors.warning
                          : AppColors.success,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                '${product.stockQuantity} units',
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: product.isOutOfStock
                      ? AppColors.error
                      : product.isLowStock
                          ? AppColors.warning
                          : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),

        // Status Badge
        DataCell(AppStatusBadge(status: product.status)),

        // Actions
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'Edit Product',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () => context.go('/admin/products/${product.id}/edit'),
              ),
              IconButton(
                icon: const Icon(Icons.tune_rounded, size: 18, color: AppColors.earthBrown),
                tooltip: 'Adjust Stock',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () async {
                  final adjusted = await StockAdjustmentDialog.show(
                    context,
                    product: product,
                    onAdjust: (change, reason) async {
                      final repo = ref.read(productRepositoryProvider);
                      await repo.adjustInventory(product.id, quantityChange: change, reason: reason);
                    },
                  );

                  if (adjusted == true) {
                    ref.invalidate(productsListProvider);
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                tooltip: 'Delete Product',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () async {
                  final confirmed = await AppConfirmationDialog.show(
                    context,
                    title: 'Delete Product',
                    message: 'Are you sure you want to delete "${product.name}"? If existing customer orders reference this product, backend integrity rules will reject deletion.',
                    confirmLabel: 'Delete',
                    isDestructive: true,
                  );

                  if (confirmed == true && context.mounted) {
                    final repo = ref.read(productRepositoryProvider);
                    try {
                      await repo.deleteProduct(product.id);
                      ref.invalidate(productsListProvider);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(backgroundColor: AppColors.error, content: Text(e.toString())),
                        );
                      }
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
