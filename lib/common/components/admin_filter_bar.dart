import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';

class AdminFilterItem {
  final double desktopWidth;
  final Widget child;

  const AdminFilterItem({required this.desktopWidth, required this.child});
}

/// Shared search + filter bar card used across all Admin Management screens.
class AdminFilterBar extends StatelessWidget {
  final Widget searchField;
  final List<AdminFilterItem> filters;
  final double wideBreakpoint;
  final double compactBreakpoint;
  final double maxSearchWidth;

  const AdminFilterBar({
    super.key,
    required this.searchField,
    this.filters = const [],
    this.wideBreakpoint = 780,
    this.compactBreakpoint = 500,
    this.maxSearchWidth = 320,
  });

  @override
  Widget build(BuildContext context) {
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
          final isWide = constraints.maxWidth >= wideBreakpoint;
          final isCompact = constraints.maxWidth < compactBreakpoint;

          final compactSearch = ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxSearchWidth),
            child: searchField,
          );

          if (isWide) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: compactSearch,
                  ),
                ),
                for (final filter in filters) ...[
                  const SizedBox(width: 12),
                  SizedBox(width: filter.desktopWidth, child: filter.child),
                ],
              ],
            );
          }

          if (filters.isEmpty) {
            return isCompact
                ? searchField
                : Align(alignment: Alignment.centerLeft, child: compactSearch);
          }

          if (isCompact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                for (final filter in filters) ...[
                  const SizedBox(height: 10),
                  filter.child,
                ],
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 10),
              if (filters.length <= 2)
                Row(
                  children: [
                    for (int i = 0; i < filters.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(child: filters[i].child),
                    ],
                  ],
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final filter in filters)
                      SizedBox(width: filter.desktopWidth, child: filter.child),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}
