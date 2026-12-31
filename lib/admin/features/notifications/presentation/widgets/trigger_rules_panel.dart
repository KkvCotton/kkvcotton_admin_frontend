import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/models/notification_model.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_row_actions_menu.dart';
import 'package:kkvcotton_admin_frontend/common/components/empty_state_view.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

/// Shared trigger rules list used by both the Automated Triggers tab and the
/// dedicated Automated Notification Triggers screen.
class TriggerRulesListPanel extends StatelessWidget {
  final List<NotificationTriggerModel> triggers;
  final Map<int, NotificationTriggerModel> pendingEdits;
  final ValueChanged<NotificationTriggerModel> onTriggerChanged;

  const TriggerRulesListPanel({
    super.key,
    required this.triggers,
    required this.pendingEdits,
    required this.onTriggerChanged,
  });

  NotificationTriggerModel _effective(NotificationTriggerModel item) =>
      pendingEdits[item.id] ?? item;

  String _audienceLabel(String raw) {
    switch (raw.toUpperCase()) {
      case 'CUSTOMER':
      case 'ALL_CUSTOMERS':
        return 'Customer';
      case 'ADMIN':
      case 'ADMIN_TEAM':
        return 'Admin Ops';
      default:
        return raw
            .split('_')
            .where((p) => p.isNotEmpty)
            .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
            .join(' ');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (triggers.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: AppSpacing.roundedLg,
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: AppSpacing.cardShadow,
        ),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: const EmptyStateView(
          title: 'No Matching Triggers',
          message:
              'No automated notification triggers matched the current search or filter criteria.',
        ),
      );
    }

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: Column(
        children: [
          for (int i = 0; i < triggers.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: AppColors.borderSubtle),
            _buildRow(context, _effective(triggers[i])),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(BuildContext context, NotificationTriggerModel trigger) {
    final controls = Wrap(
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _ChannelTogglePill(
          label: 'Email',
          selected: trigger.emailEnabled,
          onTap: () => onTriggerChanged(
            trigger.copyWith(emailEnabled: !trigger.emailEnabled),
          ),
        ),
        _ChannelTogglePill(
          label: 'SMS',
          selected: trigger.smsEnabled,
          onTap: () => onTriggerChanged(
            trigger.copyWith(smsEnabled: !trigger.smsEnabled),
          ),
        ),
        _ChannelTogglePill(
          label: 'Push',
          selected: trigger.pushEnabled,
          onTap: () => onTriggerChanged(
            trigger.copyWith(pushEnabled: !trigger.pushEnabled),
          ),
        ),
        AdminRowActionsMenu(
          items: [
            AdminRowActionItem(
              label: 'Edit Template',
              icon: Icons.edit_outlined,
              onTap: () => context.go(
                '/admin/notifications/triggers/${trigger.id}/template',
              ),
            ),
            AdminRowActionItem(
              label: trigger.active ? 'Pause Trigger' : 'Activate Trigger',
              icon: trigger.active
                  ? Icons.pause_circle_outline
                  : Icons.check_circle_outline,
              isDestructive: trigger.active,
              onTap: () =>
                  onTriggerChanged(trigger.copyWith(active: !trigger.active)),
            ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 780;
        return Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          trigger.name,
                          style: AppTypography.titleMedium.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warmCream,
                            borderRadius: AppSpacing.roundedFull,
                          ),
                          child: Text(
                            _audienceLabel(trigger.targetAudience),
                            style: AppTypography.captionBold.copyWith(
                              color: AppColors.earthBrownDark,
                            ),
                          ),
                        ),
                        InkWell(
                          onTap: () => onTriggerChanged(
                            trigger.copyWith(active: !trigger.active),
                          ),
                          borderRadius: AppSpacing.roundedFull,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: trigger.active
                                  ? AppColors.successLight
                                  : AppColors.errorLight,
                              borderRadius: AppSpacing.roundedFull,
                            ),
                            child: Text(
                              trigger.active ? 'Active' : 'Paused',
                              style: AppTypography.captionBold.copyWith(
                                color: trigger.active
                                    ? AppColors.successDark
                                    : AppColors.errorDark,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      trigger.description,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (isCompact) ...[
                      const SizedBox(height: AppSpacing.sm),
                      controls,
                    ],
                  ],
                ),
              ),
              if (!isCompact) ...[
                const SizedBox(width: AppSpacing.lg),
                controls,
              ],
            ],
          ),
        );
      },
    );
  }
}

class _ChannelTogglePill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChannelTogglePill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedFull,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked_outlined,
              size: 16,
              color: selected ? AppColors.earthBrownDark : AppColors.textDisabled,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.bodySmall.copyWith(
                color: selected
                    ? AppColors.deepCharcoal
                    : AppColors.textSecondary,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
