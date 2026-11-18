import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'empty_state_view.dart';
import 'loading_indicator.dart';

class AppDataTable<T> extends StatelessWidget {
  final List<DataColumn> columns;
  final List<DataRow> rows;
  final bool isLoading;
  final String? emptyMessage;
  final String? emptyTitle;
  final VoidCallback? onEmptyAction;
  final String? emptyActionLabel;
  final int currentPage;
  final int totalPages;
  final int totalElements;
  final int pageSize;
  final ValueChanged<int>? onPageChanged;
  final Widget? headerAction;
  final Widget? searchWidget;
  final Widget? filterWidget;
  final String? tableTitle;

  const AppDataTable({
    super.key,
    required this.columns,
    required this.rows,
    this.isLoading = false,
    this.emptyTitle = 'No Records Found',
    this.emptyMessage = 'There are no records matching your current filter criteria.',
    this.onEmptyAction,
    this.emptyActionLabel,
    this.currentPage = 0,
    this.totalPages = 1,
    this.totalElements = 0,
    this.pageSize = 10,
    this.onPageChanged,
    this.headerAction,
    this.searchWidget,
    this.filterWidget,
    this.tableTitle,
  });

  @override
  Widget build(BuildContext context) {
    final startItem = totalElements == 0 ? 0 : (currentPage * pageSize) + 1;
    final endItem = ((currentPage + 1) * pageSize) > totalElements
        ? totalElements
        : ((currentPage + 1) * pageSize);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Table Toolbar (Title, Search, Filters, Primary Action)
          if (tableTitle != null || searchWidget != null || filterWidget != null || headerAction != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (tableTitle != null) ...[
                        Text(
                          tableTitle!,
                          style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: AppSpacing.md),
                      ],
                      ?searchWidget,
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (filterWidget != null) ...[
                        filterWidget!,
                        const SizedBox(width: AppSpacing.sm),
                      ],
                      ?headerAction,
                    ],
                  ),
                ],
              ),
            ),

          const Divider(height: 1),

          // Main Table Content or States
          if (isLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: LoadingIndicator(message: 'Retrieving data from server...'),
            )
          else if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: EmptyStateView(
                title: emptyTitle!,
                message: emptyMessage,
                actionLabel: emptyActionLabel,
                onAction: onEmptyAction,
              ),
            )
          else
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MediaQuery.sizeOf(context).width > 1200
                      ? MediaQuery.sizeOf(context).width - 320
                      : 900,
                ),
                child: DataTable(
                  columns: columns,
                  rows: rows,
                  headingRowColor: WidgetStateProperty.all(AppColors.warmCream.withValues(alpha: 0.5)),
                  dataRowMinHeight: 52,
                  dataRowMaxHeight: 64,
                  horizontalMargin: AppSpacing.lg,
                  columnSpacing: AppSpacing.lg,
                  dividerThickness: 1,
                ),
              ),
            ),

          const Divider(height: 1),

          // User-Friendly Bottom Pagination Controls
          _buildPaginationBar(context, startItem, endItem),
        ],
      ),
    );
  }

  Widget _buildPaginationBar(BuildContext context, int startItem, int endItem) {
    final effectiveTotalPages = totalPages <= 0 ? 1 : totalPages;
    final canPrev = !isLoading && currentPage > 0 && onPageChanged != null;
    final canNext = !isLoading && currentPage < (effectiveTotalPages - 1) && onPageChanged != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Range & Total Elements
          Text(
            totalElements == 0
                ? 'No records found'
                : 'Showing $startItem to $endItem of $totalElements entries',
            style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
          ),

          // Page Buttons Row
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Previous Page
              _buildPaginationNavButton(
                icon: Icons.chevron_left,
                tooltip: 'Previous page',
                enabled: canPrev,
                onTap: () => onPageChanged?.call(currentPage - 1),
              ),
              const SizedBox(width: 4),

              // Page Pills
              ..._buildPagePills(effectiveTotalPages),

              const SizedBox(width: 4),
              // Next Page
              _buildPaginationNavButton(
                icon: Icons.chevron_right,
                tooltip: 'Next page',
                enabled: canNext,
                onTap: () => onPageChanged?.call(currentPage + 1),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPaginationNavButton({
    required IconData icon,
    required String tooltip,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: enabled ? AppColors.surface : AppColors.surfaceVariant.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: enabled ? AppColors.border : AppColors.borderSubtle,
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? AppColors.deepCharcoal : AppColors.textDisabled,
          ),
        ),
      ),
    );
  }

  List<Widget> _buildPagePills(int total) {
    final List<Widget> pills = [];

    int start = (currentPage - 2).clamp(0, total - 1);
    int end = (start + 4).clamp(0, total - 1);
    if (end - start < 4) {
      start = (end - 4).clamp(0, total - 1);
    }

    if (start > 0) {
      pills.add(_buildSinglePagePill(0));
      if (start > 1) {
        pills.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text('...', style: AppTypography.caption),
          ),
        );
      }
    }

    for (int p = start; p <= end; p++) {
      pills.add(_buildSinglePagePill(p));
    }

    if (end < total - 1) {
      if (end < total - 2) {
        pills.add(
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text('...', style: AppTypography.caption),
          ),
        );
      }
      pills.add(_buildSinglePagePill(total - 1));
    }

    return pills;
  }

  Widget _buildSinglePagePill(int pageIndex) {
    final isSelected = pageIndex == currentPage;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: (!isLoading && !isSelected && onPageChanged != null)
            ? () => onPageChanged!(pageIndex)
            : null,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.earthBrown : AppColors.surface,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: isSelected ? AppColors.earthBrown : AppColors.border,
              width: 1,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '${pageIndex + 1}',
            style: AppTypography.labelSmall.copyWith(
              color: isSelected ? Colors.white : AppColors.deepCharcoal,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
