import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class AdminRowActionItem {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isDestructive;
  final bool enabled;

  const AdminRowActionItem({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDestructive = false,
    this.enabled = true,
  });
}

/// Standardized three-dot overflow menu used in the Actions column across all
/// admin management screens.
class AdminRowActionsMenu extends StatelessWidget {
  final List<AdminRowActionItem> items;
  final String tooltip;

  const AdminRowActionsMenu({
    super.key,
    required this.items,
    this.tooltip = 'Actions',
  });

  @override
  Widget build(BuildContext context) {
    final visibleItems = items.where((item) => item.enabled).toList();
    if (visibleItems.isEmpty) {
      return const SizedBox(width: 36, height: 36);
    }

    return PopupMenuButton<int>(
      tooltip: tooltip,
      padding: EdgeInsets.zero,
      splashRadius: 20,
      color: AppColors.surfaceCard,
      surfaceTintColor: Colors.transparent,
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedMd,
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      icon: const Icon(
        Icons.more_vert,
        size: 20,
        color: AppColors.textSecondary,
      ),
      onSelected: (index) {
        if (index >= 0 && index < visibleItems.length) {
          visibleItems[index].onTap();
        }
      },
      itemBuilder: (context) => [
        for (int i = 0; i < visibleItems.length; i++)
          PopupMenuItem<int>(
            value: i,
            height: 40,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  visibleItems[i].icon,
                  size: 17,
                  color: visibleItems[i].isDestructive
                      ? AppColors.error
                      : AppColors.textSecondary,
                ),
                const SizedBox(width: 10),
                Text(
                  visibleItems[i].label,
                  style: AppTypography.bodySmall.copyWith(
                    color: visibleItems[i].isDestructive
                        ? AppColors.error
                        : AppColors.deepCharcoal,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
