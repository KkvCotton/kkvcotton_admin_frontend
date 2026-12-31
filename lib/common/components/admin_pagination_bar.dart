import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

/// Compact rows-per-page dropdown shared across all admin pagination footers.
class AdminPageSizeSelector extends StatelessWidget {
  final int value;
  final List<int> options;
  final ValueChanged<int> onChanged;

  const AdminPageSizeSelector({
    super.key,
    required this.value,
    this.options = const [10, 20, 50, 100],
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final normalizedOptions = <int>{...options, value}.toList()..sort();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Show',
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 8),
        Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppSpacing.roundedMd,
            border: Border.all(color: AppColors.border),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: value,
              isDense: true,
              icon: const Icon(
                Icons.keyboard_arrow_down_rounded,
                size: 18,
                color: AppColors.textSecondary,
              ),
              dropdownColor: AppColors.surface,
              borderRadius: AppSpacing.roundedMd,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w600,
              ),
              items: [
                for (final opt in normalizedOptions)
                  DropdownMenuItem<int>(
                    value: opt,
                    child: Text('$opt'),
                  ),
              ],
              onChanged: (next) {
                if (next != null && next != value) {
                  onChanged(next);
                }
              },
            ),
          ),
        ),
      ],
    );
  }
}

/// Shared pagination footer (`Showing 1–6 of 6 items`, `Show [10]`, `Previous [1] Next`)
/// across admin management views.
class AdminPaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalElements;
  final int pageSize;
  final String itemLabel;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<int>? onPageSizeChanged;
  final List<int> pageSizeOptions;
  final bool showTopBorder;

  const AdminPaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalElements,
    required this.pageSize,
    required this.itemLabel,
    required this.onPageChanged,
    this.onPageSizeChanged,
    this.pageSizeOptions = const [10, 20, 50, 100],
    this.showTopBorder = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveTotalPages = totalPages > 0 ? totalPages : 1;
    final effectivePageSize = pageSize > 0 ? pageSize : 10;

    final startItem = totalElements == 0
        ? 0
        : (currentPage * effectivePageSize) + 1;
    final endItem = ((currentPage + 1) * effectivePageSize) > totalElements
        ? totalElements
        : ((currentPage + 1) * effectivePageSize);

    final canPrev = currentPage > 0;
    final canNext = currentPage < effectiveTotalPages - 1;

    int startPage = (currentPage - 1).clamp(0, effectiveTotalPages - 1);
    int endPage = (startPage + 2).clamp(0, effectiveTotalPages - 1);
    if (endPage - startPage < 2) {
      startPage = (endPage - 2).clamp(0, effectiveTotalPages - 1);
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: showTopBorder
          ? const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.borderSubtle)),
            )
          : null,
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Wrap(
            spacing: 14,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                totalElements == 0
                    ? 'Showing 0 $itemLabel'
                    : 'Showing $startItem–$endItem of $totalElements $itemLabel',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              if (onPageSizeChanged != null)
                AdminPageSizeSelector(
                  value: effectivePageSize,
                  options: pageSizeOptions,
                  onChanged: onPageSizeChanged!,
                ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _PaginationTextButton(
                label: 'Previous',
                enabled: canPrev,
                onTap: () => onPageChanged(currentPage - 1),
              ),
              const SizedBox(width: 6),
              for (int p = startPage; p <= endPage; p++) ...[
                _PaginationNumberButton(
                  pageNumber: p + 1,
                  selected: p == currentPage,
                  onTap: () => onPageChanged(p),
                ),
                const SizedBox(width: 6),
              ],
              _PaginationTextButton(
                label: 'Next',
                enabled: canNext,
                onTap: () => onPageChanged(currentPage + 1),
              ),
            ],
          ),
        ],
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
          color: enabled
              ? AppColors.surface
              : AppColors.warmCream.withValues(alpha: 0.4),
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
