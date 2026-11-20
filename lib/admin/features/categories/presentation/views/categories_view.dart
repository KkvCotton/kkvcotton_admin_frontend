import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/data/models/category_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/providers/category_provider.dart';

class CategoriesView extends ConsumerWidget {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final categoriesAsync = ref.watch(categoriesListProvider);
    final filter = ref.watch(categoryFilterProvider);

    return AdminLayout(
      title: 'Category Management',
      subtitle: 'Organize pure cotton sarees, dhotis, shirts, and home linen product taxonomies',
      breadcrumbs: const ['KKV Cotton', 'Catalog', 'Categories'],
      primaryAction: AppButton(
        text: 'Add Category',
        icon: Icons.add,
        onPressed: () => context.go('/admin/categories/new'),
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: categoriesAsync.when(
        loading: () => AppDataTable<CategoryModel>(
          columnSpacing: 18,
          columnWidths: const {
            0: FlexColumnWidth(2.5),
            1: IntrinsicColumnWidth(),
            2: FlexColumnWidth(1.8),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: const [],
          isLoading: true,
          tableTitle: 'Textile Categories',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(categoriesListProvider),
        ),
        data: (pagedData) => AppDataTable<CategoryModel>(
          tableTitle: 'Textile Categories',
          searchWidget: AppSearchField(
            hint: 'Search by category name or slug...',
            initialValue: filter.search,
            width: 280,
            onSearch: (val) {
              ref.read(categoryFilterProvider.notifier).state = filter.copyWith(
                search: val,
                page: 0,
              );
            },
          ),
          columnSpacing: 18,
          columnWidths: const {
            0: FlexColumnWidth(2.5),
            1: IntrinsicColumnWidth(),
            2: FlexColumnWidth(1.8),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: [
            for (final cat in pagedData.content) _buildRow(context, ref, cat),
          ],
          currentPage: pagedData.page,
          totalPages: pagedData.totalPages,
          totalElements: pagedData.totalElements,
          pageSize: pagedData.size,
          onPageChanged: (newPage) {
            ref.read(categoryFilterProvider.notifier).state = filter.copyWith(
              page: newPage,
            );
          },
          emptyTitle: 'No Categories Found',
          emptyMessage:
              'No product categories are currently configured in the database.',
          emptyActionLabel: 'Add Category',
          onEmptyAction: () => context.go('/admin/categories/new'),
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('Category')),
      DataColumn(label: Text('Slug')),
      DataColumn(label: Text('Parent Category')),
      DataColumn(label: Text('Display Order')),
      DataColumn(label: Text('Status')),
      DataColumn(label: Text('Actions')),
    ];
  }

  DataRow _buildRow(
    BuildContext context,
    WidgetRef ref,
    CategoryModel category,
  ) {
    return DataRow(
      cells: [
        DataCell(
          Row(
            children: [
              ClipRRect(
                borderRadius: AppSpacing.roundedSm,
                child: Container(
                  width: 40,
                  height: 40,
                  color: AppColors.warmCream,
                  child:
                      category.imageUrl != null && category.imageUrl!.isNotEmpty
                      ? Image.network(
                          category.imageUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              const Icon(
                                Icons.category_outlined,
                                size: 20,
                                color: AppColors.earthBrown,
                              ),
                        )
                      : const Icon(
                          Icons.category_outlined,
                          color: AppColors.earthBrown,
                          size: 20,
                        ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tooltip(
                      message: category.name,
                      child: Text(
                        category.name,
                        style: AppTypography.tableCellBold,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (category.description != null &&
                        category.description!.isNotEmpty)
                      Text(
                        category.description!,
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

        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedSm,
              border: Border.all(color: AppColors.border),
            ),
            child: Text(category.slug, style: AppTypography.codeSmall),
          ),
        ),

        DataCell(
          Text(
            category.parentName ?? 'Root Category',
            style: AppTypography.tableCellSecondary,
          ),
        ),

        DataCell(
          Text('#${category.displayOrder}', style: AppTypography.tableCellBold),
        ),

        DataCell(AppStatusBadge.active(category.active)),

        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
                tooltip: 'Edit Category',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () => context.go('/admin/categories/${category.id}/edit'),
              ),
              IconButton(
                icon: Icon(
                  category.active ? Icons.toggle_on : Icons.toggle_off,
                  size: 24,
                  color: category.active
                      ? AppColors.success
                      : AppColors.textTertiary,
                ),
                tooltip: category.active ? 'Deactivate' : 'Activate',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () async {
                  final repo = ref.read(categoryRepositoryProvider);
                  try {
                    await repo.toggleCategoryStatus(
                      category.id,
                      !category.active,
                    );
                    ref.invalidate(categoriesListProvider);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to update status: $e')),
                      );
                    }
                  }
                },
              ),
              IconButton(
                icon: const Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: AppColors.error,
                ),
                tooltip: 'Delete Category',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () async {
                  final confirmed = await AppConfirmationDialog.show(
                    context,
                    title: 'Delete Category',
                    message:
                        'Are you sure you want to delete category "${category.name}"? If products are linked to this category, the backend will prevent deletion.',
                    confirmLabel: 'Delete',
                    isDestructive: true,
                  );

                  if (confirmed == true && context.mounted) {
                    final repo = ref.read(categoryRepositoryProvider);
                    try {
                      await repo.deleteCategory(category.id);
                      ref.invalidate(categoriesListProvider);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.error,
                            content: Text(e.toString()),
                          ),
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
