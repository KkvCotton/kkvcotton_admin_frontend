import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/data/models/category_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/providers/category_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class CategoriesView extends ConsumerStatefulWidget {
  const CategoriesView({super.key});

  @override
  ConsumerState<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends ConsumerState<CategoriesView> {
  int? _filterResetCounter;

  void _resetFilters() {
    ref.read(categoryFilterProvider.notifier).state =
        const CategoryFilterState();
    setState(() {
      _filterResetCounter = (_filterResetCounter ?? 0) + 1;
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final categoriesAsync = ref.watch(categoriesListProvider);
    final filter = ref.watch(categoryFilterProvider);

    return AdminLayout(
      title: 'Category Management',
      subtitle:
          'Organize storefront taxonomy, parent-child hierarchies, display ordering, and SEO metadata.',
      breadcrumbs: const ['KKV Cotton', 'Catalog', 'Categories'],
      primaryAction: ElevatedButton.icon(
        onPressed: () => context.go('/admin/categories/new'),
        icon: const Icon(Icons.add, size: 17),
        label: const Text('Add Category'),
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
          _buildFilterBar(filter),
          const SizedBox(height: AppSpacing.md),
          categoriesAsync.when(
            loading: () => _buildCardShell(
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
                child: LoadingIndicator(
                  message: 'Loading catalog categories from backend...',
                ),
              ),
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.invalidate(categoriesListProvider),
            ),
            data: (pagedData) =>
                _buildCategoriesTableCard(context, filter, pagedData),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(CategoryFilterState filter) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;
          final isCompact = constraints.maxWidth < 460;

          final searchField = AppSearchField(
            key: ValueKey('categories-search-${_filterResetCounter ?? 0}'),
            hint: 'Search categories by name or slug...',
            initialValue: filter.search,
            onSearch: (val) {
              ref.read(categoryFilterProvider.notifier).state =
                  ref.read(categoryFilterProvider).copyWith(
                        search: val,
                        page: 0,
                      );
            },
          );

          final hierarchyDropdown = AppDropdown<String?>(
            value: filter.hierarchy,
            hint: 'All Hierarchies',
            width: isWide ? 200 : null,
            isExpanded: true,
            items: const [
              DropdownMenuItem<String?>(
                value: null,
                child: Text('All Hierarchies'),
              ),
              DropdownMenuItem<String?>(
                value: 'ROOT',
                child: Text('Root Categories'),
              ),
              DropdownMenuItem<String?>(
                value: 'CHILD',
                child: Text('Sub-Categories'),
              ),
            ],
            onChanged: (val) {
              ref.read(categoryFilterProvider.notifier).state =
                  ref.read(categoryFilterProvider).copyWith(
                hierarchy: val,
                clearHierarchy: val == null,
                page: 0,
              );
            },
          );

          final statusDropdown = AppDropdown<bool?>(
            value: filter.activeOnly,
            hint: 'All Statuses',
            width: isWide ? 185 : null,
            isExpanded: true,
            items: const [
              DropdownMenuItem<bool?>(
                value: null,
                child: Text('All Statuses'),
              ),
              DropdownMenuItem<bool?>(
                value: true,
                child: Text('Active'),
              ),
              DropdownMenuItem<bool?>(
                value: false,
                child: Text('Inactive'),
              ),
            ],
            onChanged: (val) {
              ref.read(categoryFilterProvider.notifier).state =
                  ref.read(categoryFilterProvider).copyWith(
                activeOnly: val,
                clearActiveOnly: val == null,
                page: 0,
              );
            },
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 12),
                hierarchyDropdown,
                const SizedBox(width: 12),
                statusDropdown,
              ],
            );
          }

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                const SizedBox(height: 10),
                hierarchyDropdown,
                const SizedBox(height: 10),
                statusDropdown,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: hierarchyDropdown),
                  const SizedBox(width: 10),
                  Expanded(child: statusDropdown),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCardShell({required Widget child}) {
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

  Widget _buildCategoriesTableCard(
    BuildContext context,
    CategoryFilterState filter,
    PagedResponse<CategoryModel> pagedData,
  ) {
    final categories = pagedData.content;

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (categories.isEmpty)
            _buildEmptyState(context, filter)
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final tableWidth =
                    constraints.maxWidth > 820 ? constraints.maxWidth : 820.0;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: Table(
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      columnWidths: const {
                        0: FixedColumnWidth(72),
                        1: FlexColumnWidth(2.4),
                        2: FlexColumnWidth(1.5),
                        3: FlexColumnWidth(1.1),
                        4: FlexColumnWidth(0.9),
                        5: FlexColumnWidth(1.0),
                        6: FixedColumnWidth(120),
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
                              Text('Order', style: AppTypography.tableHeader),
                            ),
                            _headerCell(
                              Text('Category', style: AppTypography.tableHeader),
                            ),
                            _headerCell(
                              Text('Slug', style: AppTypography.tableHeader),
                            ),
                            _headerCell(
                              Text('Parent', style: AppTypography.tableHeader),
                            ),
                            _headerCell(
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Products',
                                  style: AppTypography.tableHeader,
                                ),
                              ),
                            ),
                            _headerCell(
                              Center(
                                child: Text(
                                  'Status',
                                  style: AppTypography.tableHeader,
                                ),
                              ),
                            ),
                            _headerCell(
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Actions',
                                  style: AppTypography.tableHeader,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Data Rows
                        for (final cat in categories)
                          _buildCategoryRow(context, ref, cat),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (pagedData.totalPages > 1 ||
                pagedData.totalElements > categories.length) ...[
              const Divider(height: 1, color: AppColors.borderSubtle),
              _buildPaginationFooter(ref, filter, pagedData),
            ],
          ],
        ],
      ),
    );
  }

  Widget _headerCell(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: child,
    );
  }

  TableRow _buildCategoryRow(
    BuildContext context,
    WidgetRef ref,
    CategoryModel category,
  ) {
    return TableRow(
      decoration: const BoxDecoration(color: AppColors.surfaceCard),
      children: [
        // 1. Order
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(
            '${category.displayOrder}',
            style: AppTypography.tableCellBold.copyWith(
              color: AppColors.deepCharcoal,
            ),
          ),
        ),

        // 2. Thumbnail + Name
        InkWell(
          onTap: () => context.go('/admin/categories/${category.id}/edit'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
                    child:
                        category.imageUrl != null && category.imageUrl!.isNotEmpty
                            ? Image.network(
                                category.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.category_outlined,
                                  size: 20,
                                  color: AppColors.earthBrown,
                                ),
                              )
                            : const Icon(
                                Icons.category_outlined,
                                size: 20,
                                color: AppColors.earthBrown,
                              ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    category.name,
                    style: AppTypography.tableCellBold.copyWith(
                      color: AppColors.deepCharcoal,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),

        // 3. Slug
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(
            '/${category.slug}',
            style: AppTypography.tableCellSecondary,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        // 4. Parent
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(
            category.parentName ?? 'Root',
            style: AppTypography.tableCellSecondary,
            overflow: TextOverflow.ellipsis,
          ),
        ),

        // 5. Products Count
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Align(
            alignment: Alignment.centerRight,
            child: Text(
              '${category.productCount}',
              style: AppTypography.tableCellBold.copyWith(
                color: AppColors.deepCharcoal,
              ),
            ),
          ),
        ),

        // 6. Status Pill
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Center(
            child: _StatusPill(
              label: category.active ? 'Active' : 'Inactive',
              bgColor: category.active
                  ? AppColors.successLight
                  : AppColors.surfaceVariant,
              textColor: category.active
                  ? AppColors.success
                  : AppColors.textSecondary,
            ),
          ),
        ),

        // 7. Actions (Edit + overflow)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 32),
                tooltip: 'More actions',
                onSelected: (val) async {
                  if (val == 'view') {
                    await _showCategoryViewDialog(context, category);
                  } else if (val == 'edit') {
                    context.go('/admin/categories/${category.id}/edit');
                  } else if (val == 'toggle') {
                    await _toggleCategory(context, ref, category);
                  } else if (val == 'delete') {
                    await _deleteCategory(context, ref, category);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'view',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.visibility_outlined,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'View Category',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Edit Category',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Row(
                      children: [
                        Icon(
                          category.active
                              ? Icons.visibility_off_outlined
                              : Icons.check_circle_outline,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          category.active ? 'Deactivate' : 'Activate',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete_outline,
                          size: 16,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Delete Category',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context, CategoryFilterState filter) {
    final hasFilters = filter.hasActiveFilters;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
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
                child: Icon(
                  hasFilters
                      ? Icons.filter_alt_off_outlined
                      : Icons.category_outlined,
                  size: 26,
                  color: AppColors.earthBrown,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                hasFilters
                    ? 'No matching categories'
                    : 'No categories found',
                style: AppTypography.headlineSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                hasFilters
                    ? 'No categories match the current search, hierarchy, or status filters. Try resetting your filters.'
                    : 'No product categories are currently configured in the database. Create your first category to organize the catalog.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              Wrap(
                spacing: 12,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  if (hasFilters)
                    OutlinedButton.icon(
                      onPressed: _resetFilters,
                      icon: const Icon(Icons.refresh, size: 17),
                      label: const Text('Reset Filters'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.deepCharcoal,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 13,
                        ),
                        textStyle: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppSpacing.roundedMd,
                        ),
                      ),
                    ),
                  ElevatedButton.icon(
                    onPressed: () => context.go('/admin/categories/new'),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Add Category'),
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
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaginationFooter(
    WidgetRef ref,
    CategoryFilterState filter,
    PagedResponse<CategoryModel> pagedData,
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Showing $startItem–$endItem of $totalElements categories',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: canPrev
                    ? () {
                        ref.read(categoryFilterProvider.notifier).state =
                            filter.copyWith(page: currentPage - 1);
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('Previous'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: canNext
                    ? () {
                        ref.read(categoryFilterProvider.notifier).state =
                            filter.copyWith(page: currentPage + 1);
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _showCategoryViewDialog(
    BuildContext context,
    CategoryModel category,
  ) {
    final createdLabel = category.createdAt != null
        ? DateFormat('dd MMM yyyy').format(category.createdAt!.toLocal())
        : '—';

    return showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: AppSpacing.roundedMd,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: AppSpacing.roundedMd,
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: category.imageUrl != null &&
                                category.imageUrl!.trim().isNotEmpty
                            ? Image.network(
                                category.imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.category_outlined,
                                  size: 24,
                                  color: AppColors.textTertiary,
                                ),
                              )
                            : const Icon(
                                Icons.category_outlined,
                                size: 24,
                                color: AppColors.textTertiary,
                              ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                category.name,
                                style: AppTypography.headlineSmall.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.deepCharcoal,
                                ),
                              ),
                              _StatusPill(
                                label: category.active ? 'Active' : 'Inactive',
                                bgColor: category.active
                                    ? AppColors.successLight
                                    : AppColors.surfaceVariant,
                                textColor: category.active
                                    ? AppColors.success
                                    : AppColors.textSecondary,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '/${category.slug}',
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      icon: const Icon(Icons.close, size: 20),
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.warmCream.withValues(alpha: 0.45),
                            borderRadius: AppSpacing.roundedMd,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Wrap(
                            spacing: 24,
                            runSpacing: 12,
                            children: [
                              _CategoryMetaChip(
                                label: 'Parent Category',
                                value: category.parentName ?? 'Root',
                              ),
                              _CategoryMetaChip(
                                label: 'Display Order',
                                value: '${category.displayOrder}',
                              ),
                              _CategoryMetaChip(
                                label: 'Products',
                                value: '${category.productCount}',
                              ),
                              _CategoryMetaChip(
                                label: 'Created',
                                value: createdLabel,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          'Description',
                          style: AppTypography.labelMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          (category.description != null &&
                                  category.description!.trim().isNotEmpty)
                              ? category.description!.trim()
                              : 'No description provided.',
                          style: AppTypography.bodySmall.copyWith(
                            color: (category.description != null &&
                                    category.description!.trim().isNotEmpty)
                                ? AppColors.textPrimary
                                : AppColors.textTertiary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceCard,
                            borderRadius: AppSpacing.roundedMd,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'SEO Metadata',
                                style: AppTypography.labelMedium.copyWith(
                                  color: AppColors.deepCharcoal,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              _CategoryMetaChip(
                                label: 'Meta Title',
                                value: (category.metaTitle != null &&
                                        category.metaTitle!.trim().isNotEmpty)
                                    ? category.metaTitle!.trim()
                                    : '—',
                              ),
                              const SizedBox(height: 8),
                              _CategoryMetaChip(
                                label: 'Meta Description',
                                value: (category.metaDescription != null &&
                                        category.metaDescription!
                                            .trim()
                                            .isNotEmpty)
                                    ? category.metaDescription!.trim()
                                    : '—',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      text: 'Close',
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton(
                      text: 'Edit Category',
                      icon: Icons.edit_outlined,
                      variant: AppButtonVariant.primary,
                      onPressed: () {
                        Navigator.of(dialogCtx).pop();
                        if (context.mounted) {
                          context.go('/admin/categories/${category.id}/edit');
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleCategory(
    BuildContext context,
    WidgetRef ref,
    CategoryModel category,
  ) async {
    try {
      await ref
          .read(categoryRepositoryProvider)
          .toggleCategoryStatus(category.id, !category.active);
      ref.invalidate(categoriesListProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update status: $e')),
        );
      }
    }
  }

  Future<void> _deleteCategory(
    BuildContext context,
    WidgetRef ref,
    CategoryModel category,
  ) async {
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Category',
      message:
          'Are you sure you want to delete category "${category.name}"? If products are linked to this category, the backend will prevent deletion.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(categoryRepositoryProvider).deleteCategory(category.id);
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
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _StatusPill({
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

class _CategoryMetaChip extends StatelessWidget {
  final String label;
  final String value;

  const _CategoryMetaChip({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
