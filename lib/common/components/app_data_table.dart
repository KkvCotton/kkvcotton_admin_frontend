import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'admin_pagination_bar.dart';
import 'empty_state_view.dart';
import 'loading_indicator.dart';

class AppDataTable<T> extends StatefulWidget {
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
  final ValueChanged<int>? onPageSizeChanged;
  final Widget? headerAction;
  final Widget? searchWidget;
  final Widget? filterWidget;
  final String? tableTitle;
  final double? columnSpacing;
  final double? horizontalMargin;
  final double? minWidth;
  final Map<int, TableColumnWidth>? columnWidths;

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
    this.onPageSizeChanged,
    this.headerAction,
    this.searchWidget,
    this.filterWidget,
    this.tableTitle,
    this.columnSpacing,
    this.horizontalMargin,
    this.minWidth,
    this.columnWidths,
  });

  @override
  State<AppDataTable<T>> createState() => _AppDataTableState<T>();
}

class _AppDataTableState<T> extends State<AppDataTable<T>> {
  late final ScrollController _horizontalScrollController;

  @override
  void initState() {
    super.initState();
    _horizontalScrollController = ScrollController();
  }

  @override
  void dispose() {
    _horizontalScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final startItem = widget.totalElements == 0 ? 0 : (widget.currentPage * widget.pageSize) + 1;
    final endItem = ((widget.currentPage + 1) * widget.pageSize) > widget.totalElements
        ? widget.totalElements
        : ((widget.currentPage + 1) * widget.pageSize);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Table Toolbar (Title, Search, Filters, Primary Action)
          if (widget.tableTitle != null || widget.searchWidget != null || widget.filterWidget != null || widget.headerAction != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Wrap(
                    spacing: AppSpacing.md,
                    runSpacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (widget.tableTitle != null)
                        Text(
                          widget.tableTitle!,
                          style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ?widget.searchWidget,
                    ],
                  ),
                  Wrap(
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (widget.filterWidget != null) widget.filterWidget!,
                      ?widget.headerAction,
                    ],
                  ),
                ],
              ),
            ),

          const Divider(height: 1),

          // Main Table Content or States
          if (widget.isLoading)
            const Padding(
              padding: EdgeInsets.all(AppSpacing.xl),
              child: LoadingIndicator(message: 'Retrieving data from server...'),
            )
          else if (widget.rows.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: EmptyStateView(
                title: widget.emptyTitle!,
                message: widget.emptyMessage,
                actionLabel: widget.emptyActionLabel,
                onAction: widget.onEmptyAction,
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final double effectiveSpacing = widget.columnSpacing ?? 20.0;
                final double effectiveMargin = widget.horizontalMargin ?? AppSpacing.lg;
                final double minTableWidth = widget.minWidth ?? 800.0;
                final double tableWidth = math.max(constraints.maxWidth, minTableWidth);

                final Widget tableWidget;
                if (widget.columnWidths != null) {
                  tableWidget = Table(
                    columnWidths: widget.columnWidths!,
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    border: const TableBorder(
                      horizontalInside: BorderSide(color: AppColors.borderSubtle, width: 1),
                    ),
                    children: [
                      // Header Row
                      TableRow(
                        decoration: BoxDecoration(
                          color: AppColors.warmCream.withValues(alpha: 0.5),
                        ),
                        children: [
                          for (int i = 0; i < widget.columns.length; i++)
                            Container(
                              constraints: const BoxConstraints(minHeight: 48),
                              alignment: Alignment.centerLeft,
                              padding: EdgeInsets.symmetric(
                                horizontal: (effectiveSpacing / 2).clamp(6.0, 16.0),
                                vertical: 10,
                              ),
                              child: DefaultTextStyle(
                                style: AppTypography.tableHeader,
                                child: widget.columns[i].label,
                              ),
                            ),
                        ],
                      ),
                      // Data Rows
                      for (int r = 0; r < widget.rows.length; r++)
                        TableRow(
                          decoration: BoxDecoration(
                            color: widget.rows[r].color?.resolve({}) ?? Colors.transparent,
                          ),
                          children: [
                            for (int c = 0; c < widget.rows[r].cells.length; c++)
                              Container(
                                constraints: const BoxConstraints(minHeight: 56),
                                alignment: Alignment.centerLeft,
                                padding: EdgeInsets.symmetric(
                                  horizontal: (effectiveSpacing / 2).clamp(6.0, 16.0),
                                  vertical: 8.0,
                                ),
                                child: widget.rows[r].cells[c].child,
                              ),
                          ],
                        ),
                    ],
                  );
                } else {
                  tableWidget = DataTable(
                    columns: widget.columns,
                    rows: widget.rows,
                    headingRowColor: WidgetStateProperty.all(
                      AppColors.warmCream.withValues(alpha: 0.5),
                    ),
                    headingRowHeight: 48,
                    dataRowMinHeight: 56,
                    dataRowMaxHeight: 68,
                    horizontalMargin: effectiveMargin,
                    columnSpacing: effectiveSpacing,
                    dividerThickness: 1,
                  );
                }

                return RawScrollbar(
                  controller: _horizontalScrollController,
                  thumbVisibility: true,
                  trackVisibility: false,
                  thickness: 5.0,
                  radius: const Radius.circular(4),
                  thumbColor: AppColors.earthBrown.withValues(alpha: 0.45),
                  padding: const EdgeInsets.only(bottom: 2),
                  child: SingleChildScrollView(
                    controller: _horizontalScrollController,
                    scrollDirection: Axis.horizontal,
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      width: tableWidth,
                      child: tableWidget,
                    ),
                  ),
                );
              },
            ),

          const Divider(height: 1),

          // User-Friendly Bottom Pagination Controls
          _buildPaginationBar(context, startItem, endItem),
        ],
      ),
    );
  }

  Widget _buildPaginationBar(BuildContext context, int startItem, int endItem) {
    final effectiveTotalPages = widget.totalPages <= 0 ? 1 : widget.totalPages;
    final canPrev = !widget.isLoading && widget.currentPage > 0 && widget.onPageChanged != null;
    final canNext = !widget.isLoading && widget.currentPage < (effectiveTotalPages - 1) && widget.onPageChanged != null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: 10),
      child: Wrap(
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.sm,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          // Range & Total Elements + Page Size Selector
          Wrap(
            spacing: 14,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                widget.totalElements == 0
                    ? 'No records found'
                    : 'Showing $startItem to $endItem of ${widget.totalElements} entries',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (widget.onPageSizeChanged != null)
                AdminPageSizeSelector(
                  value: widget.pageSize > 0 ? widget.pageSize : 10,
                  onChanged: widget.onPageSizeChanged!,
                ),
            ],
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
                onTap: () => widget.onPageChanged?.call(widget.currentPage - 1),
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
                onTap: () => widget.onPageChanged?.call(widget.currentPage + 1),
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

    int start = (widget.currentPage - 2).clamp(0, total - 1);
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
    final isSelected = pageIndex == widget.currentPage;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        onTap: (!widget.isLoading && !isSelected && widget.onPageChanged != null)
            ? () => widget.onPageChanged!(pageIndex)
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
