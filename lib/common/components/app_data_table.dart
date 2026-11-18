import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'app_button.dart';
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

          // Pagination Controls
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Showing $startItem to $endItem of $totalElements entries',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppButton(
                      text: 'Previous',
                      variant: AppButtonVariant.outline,
                      height: 34,
                      icon: Icons.chevron_left,
                      onPressed: (!isLoading && currentPage > 0 && onPageChanged != null)
                          ? () => onPageChanged!(currentPage - 1)
                          : null,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.warmCream,
                        borderRadius: AppSpacing.roundedSm,
                        border: Border.all(color: AppColors.border, width: 1),
                      ),
                      child: Text(
                        'Page ${currentPage + 1} of ${totalPages > 0 ? totalPages : 1}',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton(
                      text: 'Next',
                      variant: AppButtonVariant.outline,
                      height: 34,
                      icon: Icons.chevron_right,
                      onPressed: (!isLoading && currentPage < (totalPages - 1) && onPageChanged != null)
                          ? () => onPageChanged!(currentPage + 1)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
