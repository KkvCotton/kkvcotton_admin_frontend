import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/models/notification_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/providers/notification_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/widgets/trigger_rules_panel.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_filter_bar.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_pagination_bar.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_row_actions_menu.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/empty_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class NotificationsManagementView extends ConsumerStatefulWidget {
  const NotificationsManagementView({super.key});

  @override
  ConsumerState<NotificationsManagementView> createState() =>
      _NotificationsManagementViewState();
}

class _NotificationsManagementViewState
    extends ConsumerState<NotificationsManagementView> {
  static final NumberFormat _countFormat = NumberFormat.decimalPattern();
  static final DateFormat _dateOnlyFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _timeOnlyFormat = DateFormat('hh:mm a');
  static final DateFormat _fullDateTimeFormat =
      DateFormat('dd MMM yyyy, hh:mm a');

  int _filterResetCounter = 0;
  final Map<int, NotificationTriggerModel> _pendingTriggerEdits = {};
  bool _isSavingTriggers = false;

  void _refreshAll() {
    ref.invalidate(notificationOverviewProvider);
    ref.invalidate(adminAlertsProvider);
    ref.invalidate(broadcastsListProvider);
    ref.invalidate(triggersListProvider);
    ref.invalidate(dedicatedTriggersListProvider);
  }

  void _switchTab(NotificationTab tab) {
    setState(() => _filterResetCounter++);
    ref.read(notificationFilterProvider.notifier).state =
        NotificationFilterState(activeTab: tab);
  }

  String _formatRelativeTimestamp(DateTime rawDate) {
    final local = rawDate.toLocal();
    final now = DateTime.now();
    final diff = now.difference(local);

    if (diff.inSeconds < 60 && !diff.isNegative) {
      return 'Just now';
    }
    if (diff.inMinutes < 60 && !diff.isNegative) {
      final mins = diff.inMinutes;
      return '$mins ${mins == 1 ? 'min' : 'mins'} ago';
    }
    if (diff.inHours < 6 && !diff.isNegative) {
      final hrs = diff.inHours;
      return '$hrs ${hrs == 1 ? 'hr' : 'hrs'} ago';
    }

    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(local.year, local.month, local.day);
    if (targetDay == today) {
      return 'Today, ${_timeOnlyFormat.format(local)}';
    }
    if (targetDay == today.subtract(const Duration(days: 1))) {
      return 'Yesterday, ${_timeOnlyFormat.format(local)}';
    }
    return _fullDateTimeFormat.format(local);
  }

  Future<void> _markAlertRead(AdminAlertModel alert) async {
    try {
      await ref
          .read(notificationRepositoryProvider)
          .markAlertRead(alert.alertKey);
      _refreshAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to mark alert read: $e'),
          ),
        );
      }
    }
  }

  Future<void> _openAlertTarget(AdminAlertModel alert) async {
    if (!alert.read) {
      try {
        await ref
            .read(notificationRepositoryProvider)
            .markAlertRead(alert.alertKey);
        _refreshAll();
      } catch (_) {}
    }
    if (mounted) {
      context.go(alert.targetRoute);
    }
  }

  Future<void> _markAllRead() async {
    try {
      await ref.read(notificationRepositoryProvider).markAllAlertsRead();
      _refreshAll();
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.successDark,
              content: Text('All admin alerts marked as read.'),
              duration: Duration(seconds: 2),
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to mark all alerts read: $e'),
          ),
        );
      }
    }
  }

  Future<void> _sendBroadcastNow(NotificationBroadcastModel broadcast) async {
    try {
      await ref
          .read(notificationRepositoryProvider)
          .sendBroadcastNow(broadcast.id);
      _refreshAll();
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.successDark,
              content: Text('Broadcast "${broadcast.title}" sent successfully.'),
              duration: const Duration(seconds: 3),
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to send broadcast: $e'),
          ),
        );
      }
    }
  }

  Future<void> _deleteBroadcast(NotificationBroadcastModel broadcast) async {
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Notification',
      message:
          'Permanently delete "${broadcast.title}"? This action cannot be undone.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(notificationRepositoryProvider)
          .deleteBroadcast(broadcast.id);
      _refreshAll();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Delete failed: $e'),
          ),
        );
      }
    }
  }

  Future<void> _saveTriggerEdits(List<NotificationTriggerModel> loaded) async {
    final targets = _pendingTriggerEdits.isNotEmpty
        ? _pendingTriggerEdits.values.toList()
        : loaded;
    if (targets.isEmpty) return;

    setState(() => _isSavingTriggers = true);
    try {
      await ref
          .read(notificationRepositoryProvider)
          .saveTriggerRulesBatch(
            targets.map((t) => t.toBatchUpdateJson()).toList(),
          );
      _pendingTriggerEdits.clear();
      _refreshAll();
      if (mounted) {
        setState(() => _isSavingTriggers = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.successDark,
              content: Text('Automated trigger rules saved successfully.'),
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSavingTriggers = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to save trigger rules: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final filter = ref.watch(notificationFilterProvider);
    final overviewAsync = ref.watch(notificationOverviewProvider);

    return AdminLayout(
      title: 'Notification Management',
      subtitle:
          'Review operational alerts, schedule customer broadcasts, and manage automated order and traceability triggers.',
      breadcrumbs: const ['KKV Cotton', 'Notifications'],
      primaryAction: AppButton(
        text: 'Create Notification',
        icon: Icons.add,
        onPressed: () => context.go('/admin/notifications/new'),
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildOverviewKpis(overviewAsync),
          const SizedBox(height: AppSpacing.lg),
          _buildTabAndActionsBar(filter, overviewAsync),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppSpacing.md),
          _buildFilterBar(filter),
          const SizedBox(height: AppSpacing.md),
          _buildActiveTabContent(filter),
        ],
      ),
    );
  }

  Widget _buildOverviewKpis(
    AsyncValue<NotificationOverviewModel> overviewAsync,
  ) {
    final overview = overviewAsync.asData?.value;
    final unread = overview?.unreadAdminAlerts ?? 0;
    final sentToday = overview?.sentToday ?? 0;
    final rate = overview?.deliveryRatePercent ?? 100.0;
    final scheduled = overview?.scheduledBroadcasts ?? 0;
    final nextDate = overview?.nextScheduledAt;
    final failed = overview?.failedDeliveries ?? 0;

    final cards = [
      _NotificationKpiCard(
        label: 'Unread Admin Alerts',
        value: _countFormat.format(unread),
        subtext: unread > 0 ? '$unread require action' : 'All caught up',
        subtextColor: unread > 0 ? AppColors.errorDark : AppColors.successDark,
        icon: Icons.notifications_none_outlined,
      ),
      _NotificationKpiCard(
        label: 'Sent Today',
        value: _countFormat.format(sentToday),
        subtext: '${rate.toStringAsFixed(1)}% delivered',
        subtextColor: AppColors.successDark,
        icon: Icons.send_outlined,
      ),
      _NotificationKpiCard(
        label: 'Scheduled Broadcasts',
        value: _countFormat.format(scheduled),
        subtext: nextDate != null
            ? 'Next: ${_dateOnlyFormat.format(nextDate.toLocal())}'
            : 'None scheduled',
        subtextColor: AppColors.textSecondary,
        icon: Icons.schedule_outlined,
      ),
      _NotificationKpiCard(
        label: 'Failed Deliveries',
        value: _countFormat.format(failed),
        subtext: failed > 0 ? 'Retry queued' : 'No failed deliveries',
        subtextColor:
            failed > 0 ? AppColors.warningDark : AppColors.successDark,
        icon: Icons.error_outline,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        if (w >= 900) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.md),
                Expanded(child: cards[i]),
              ],
            ],
          );
        }
        if (w >= 540) {
          return Column(
            children: [
              Row(
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: cards[1]),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  Expanded(child: cards[2]),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(child: cards[3]),
                ],
              ),
            ],
          );
        }
        return Column(
          children: [
            for (int i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.sm),
              cards[i],
            ],
          ],
        );
      },
    );
  }

  Widget _buildTabAndActionsBar(
    NotificationFilterState filter,
    AsyncValue<NotificationOverviewModel> overviewAsync,
  ) {
    final unread = overviewAsync.asData?.value.unreadAdminAlerts ?? 0;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacing.md,
      runSpacing: AppSpacing.sm,
      children: [
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: [
            _TabPillButton(
              label: unread > 0 ? 'Admin Alerts ($unread)' : 'Admin Alerts',
              active: filter.activeTab == NotificationTab.alerts,
              onTap: () => _switchTab(NotificationTab.alerts),
            ),
            _TabPillButton(
              label: 'Customer Broadcasts',
              active: filter.activeTab == NotificationTab.broadcasts,
              onTap: () => _switchTab(NotificationTab.broadcasts),
            ),
            _TabPillButton(
              label: 'Automated Triggers',
              active: filter.activeTab == NotificationTab.triggers,
              onTap: () => _switchTab(NotificationTab.triggers),
            ),
          ],
        ),
        if (filter.activeTab == NotificationTab.alerts)
          OutlinedButton.icon(
            onPressed: unread > 0 ? _markAllRead : null,
            icon: const Icon(Icons.done_all, size: 16),
            label: const Text('Mark All Read'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.deepCharcoal,
              backgroundColor: AppColors.surface,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedMd,
              ),
              textStyle: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          )
        else if (filter.activeTab == NotificationTab.triggers)
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (_pendingTriggerEdits.isNotEmpty)
                AppButton(
                  text: 'Save Rules (${_pendingTriggerEdits.length})',
                  icon: Icons.save_outlined,
                  height: 38,
                  variant: AppButtonVariant.secondary,
                  isLoading: _isSavingTriggers,
                  onPressed: _isSavingTriggers
                      ? null
                      : () => _saveTriggerEdits(
                            ref.read(triggersListProvider).asData?.value ??
                                const [],
                          ),
                ),
              AppButton(
                text: 'Create Trigger',
                icon: Icons.add,
                height: 38,
                onPressed: () =>
                    context.go('/admin/notifications/triggers/new'),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/admin/notifications/triggers'),
                icon: const Icon(Icons.tune, size: 16),
                label: const Text('Configure Triggers'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.deepCharcoal,
                  backgroundColor: AppColors.surface,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                  textStyle: AppTypography.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }

  Widget _buildFilterBar(NotificationFilterState filter) {
    final hint = switch (filter.activeTab) {
      NotificationTab.alerts => 'Search alerts by order ID, SKU, or lot...',
      NotificationTab.broadcasts =>
        'Search broadcasts by title or announcement...',
      NotificationTab.triggers => 'Search automated trigger rules...',
    };

    final searchField = AppSearchField(
      key: ValueKey(
        'notif-search-${filter.activeTab.name}-$_filterResetCounter',
      ),
      hint: hint,
      initialValue: filter.search,
      onSearch: (val) {
        ref.read(notificationFilterProvider.notifier).state =
            filter.copyWith(search: val, page: 0);
      },
    );

    final categoryItems = switch (filter.activeTab) {
      NotificationTab.broadcasts => const [
          DropdownMenuItem<String?>(
            value: null,
            child: Text('All Categories', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'ORDERS',
            child: Text('Orders', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'OFFERS',
            child: Text('Offers & Launches', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'RESTOCK',
            child: Text('Restocks', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'TRACEABILITY',
            child: Text('Traceability', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'GENERAL',
            child: Text('General', overflow: TextOverflow.ellipsis),
          ),
        ],
      _ => const [
          DropdownMenuItem<String?>(
            value: null,
            child: Text('All Categories', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'ORDERS',
            child: Text('Orders', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'INVENTORY',
            child: Text('Inventory', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'RETURN',
            child: Text('Return', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'PAYMENTS',
            child: Text('Payments', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'TRACEABILITY',
            child: Text('Traceability', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'DELIVERIES',
            child: Text('Deliveries', overflow: TextOverflow.ellipsis),
          ),
        ],
    };

    final statusItems = switch (filter.activeTab) {
      NotificationTab.alerts => const [
          DropdownMenuItem<String?>(
            value: null,
            child: Text('All Statuses', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'UNREAD',
            child: Text('Unread', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'READ',
            child: Text('Read', overflow: TextOverflow.ellipsis),
          ),
        ],
      NotificationTab.broadcasts => const [
          DropdownMenuItem<String?>(
            value: null,
            child: Text('All Statuses', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'SENT',
            child: Text('Sent', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'SCHEDULED',
            child: Text('Scheduled', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'DRAFT',
            child: Text('Draft', overflow: TextOverflow.ellipsis),
          ),
        ],
      NotificationTab.triggers => const [
          DropdownMenuItem<String?>(
            value: null,
            child: Text('All Statuses', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'ACTIVE',
            child: Text('Active', overflow: TextOverflow.ellipsis),
          ),
          DropdownMenuItem<String?>(
            value: 'PAUSED',
            child: Text('Paused', overflow: TextOverflow.ellipsis),
          ),
        ],
    };

    final categoryDropdown = AppDropdown<String?>(
      value: filter.category,
      hint: 'All Categories',
      isExpanded: true,
      items: categoryItems,
      onChanged: (val) {
        ref.read(notificationFilterProvider.notifier).state = val == null
            ? filter.copyWith(clearCategory: true, page: 0)
            : filter.copyWith(category: val, page: 0);
      },
    );

    final statusDropdown = AppDropdown<String?>(
      value: filter.status,
      hint: 'All Statuses',
      isExpanded: true,
      items: statusItems,
      onChanged: (val) {
        ref.read(notificationFilterProvider.notifier).state = val == null
            ? filter.copyWith(clearStatus: true, page: 0)
            : filter.copyWith(status: val, page: 0);
      },
    );

    return AdminFilterBar(
      wideBreakpoint: 760,
      searchField: searchField,
      filters: [
        AdminFilterItem(desktopWidth: 185, child: categoryDropdown),
        AdminFilterItem(desktopWidth: 175, child: statusDropdown),
      ],
    );
  }

  Widget _buildActiveTabContent(NotificationFilterState filter) {
    switch (filter.activeTab) {
      case NotificationTab.alerts:
        return _buildAlertsFeed(ref.watch(adminAlertsProvider));
      case NotificationTab.broadcasts:
        return _buildBroadcastsFeed(
          filter,
          ref.watch(broadcastsListProvider),
        );
      case NotificationTab.triggers:
        return _buildTriggersFeed(ref.watch(triggersListProvider));
    }
  }

  Widget _buildListContainer({required Widget child}) {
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

  Widget _buildAlertsFeed(AsyncValue<List<AdminAlertModel>> alertsAsync) {
    return alertsAsync.when(
      loading: () => _buildListContainer(
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: LoadingIndicator(message: 'Loading operational alerts...'),
        ),
      ),
      error: (err, _) => ErrorStateView(
        error: err,
        onRetry: () => ref.invalidate(adminAlertsProvider),
      ),
      data: (alerts) {
        if (alerts.isEmpty) {
          return _buildListContainer(
            child: const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: EmptyStateView(
                title: 'No Operational Alerts',
                message:
                    'No alerts matched your filters. Operational order, stock, payment, and traceability updates appear here automatically.',
              ),
            ),
          );
        }

        return _buildListContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < alerts.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, color: AppColors.borderSubtle),
                _buildAlertRow(alerts[i]),
              ],
              AdminPaginationBar(
                currentPage: 0,
                totalPages: 1,
                totalElements: alerts.length,
                pageSize: alerts.isEmpty ? 10 : alerts.length,
                itemLabel: 'alerts',
                showTopBorder: true,
                onPageChanged: (_) {},
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAlertRow(AdminAlertModel alert) {
    final badgeSpec = _CategoryBadgeSpec.forCategory(alert.category);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 680;
        final actionButtons = AdminRowActionsMenu(
          items: [
            AdminRowActionItem(
              label: alert.actionLabel,
              icon: Icons.open_in_new_outlined,
              onTap: () => _openAlertTarget(alert),
            ),
            AdminRowActionItem(
              label: 'Mark Read',
              icon: Icons.done_outlined,
              enabled: !alert.read,
              onTap: () => _markAlertRead(alert),
            ),
          ],
        );

        final mainContent = Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    alert.title,
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight:
                          alert.read ? FontWeight.w600 : FontWeight.w700,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: badgeSpec.pillBackground,
                      borderRadius: AppSpacing.roundedFull,
                    ),
                    child: Text(
                      alert.categoryLabel,
                      style: AppTypography.captionBold.copyWith(
                        color: badgeSpec.pillTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                alert.message,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _formatRelativeTimestamp(alert.createdAt),
                style: AppTypography.caption.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
              if (isCompact) ...[
                const SizedBox(height: AppSpacing.sm),
                actionButtons,
              ],
            ],
          ),
        );

        return Container(
          color: alert.read
              ? AppColors.surface
              : AppColors.warmCream.withValues(alpha: 0.25),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.lg,
            vertical: AppSpacing.md,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: alert.read
                        ? Colors.transparent
                        : badgeSpec.unreadDotColor,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeSpec.iconBackground,
                  borderRadius: AppSpacing.roundedMd,
                ),
                alignment: Alignment.center,
                child: Icon(
                  badgeSpec.icon,
                  size: 19,
                  color: badgeSpec.iconColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              mainContent,
              if (!isCompact) ...[
                const SizedBox(width: AppSpacing.md),
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: actionButtons,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildBroadcastsFeed(
    NotificationFilterState filter,
    AsyncValue<PagedResponse<NotificationBroadcastModel>> broadcastsAsync,
  ) {
    return broadcastsAsync.when(
      loading: () => _buildListContainer(
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: LoadingIndicator(message: 'Loading customer broadcasts...'),
        ),
      ),
      error: (err, _) => ErrorStateView(
        error: err,
        onRetry: () => ref.invalidate(broadcastsListProvider),
      ),
      data: (paged) {
        final items = paged.content;
        if (items.isEmpty) {
          return _buildListContainer(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
              child: EmptyStateView(
                title: 'No Customer Broadcasts Yet',
                message:
                    'Create a customer announcement, restock alert, or festive campaign broadcast to reach storefront shoppers.',
                actionLabel: 'Create Notification',
                onAction: () => context.go('/admin/notifications/new'),
              ),
            ),
          );
        }

        return _buildListContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < items.length; i++) ...[
                if (i > 0)
                  const Divider(height: 1, color: AppColors.borderSubtle),
                _buildBroadcastRow(items[i]),
              ],
              AdminPaginationBar(
                currentPage: paged.page,
                totalPages: paged.totalPages,
                totalElements: paged.totalElements,
                pageSize: paged.size > 0 ? paged.size : filter.size,
                itemLabel: 'broadcasts',
                showTopBorder: true,
                onPageChanged: (page) {
                  ref.read(notificationFilterProvider.notifier).state = filter
                      .copyWith(page: page);
                },
                onPageSizeChanged: (size) {
                  ref.read(notificationFilterProvider.notifier).state = filter
                      .copyWith(size: size, page: 0);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBroadcastRow(NotificationBroadcastModel b) {
    final statusColors = switch (b.status) {
      'SENT' => (AppColors.successLight, AppColors.successDark, 'Sent'),
      'SCHEDULED' => (
          AppColors.warningLight,
          AppColors.warningDark,
          'Scheduled',
        ),
      _ => (AppColors.warmCream, AppColors.textSecondary, 'Draft'),
    };
    final badgeSpec = _CategoryBadgeSpec.forCategory(b.category);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 680;
          final actions = AdminRowActionsMenu(
            items: [
              AdminRowActionItem(
                label: 'Send Now',
                icon: Icons.send_outlined,
                enabled: b.status != 'SENT',
                onTap: () => _sendBroadcastNow(b),
              ),
              AdminRowActionItem(
                label: 'Delivery Logs',
                icon: Icons.analytics_outlined,
                onTap: () =>
                    context.go('/admin/notifications/${b.id}/logs'),
              ),
              AdminRowActionItem(
                label: 'Edit Notification',
                icon: Icons.edit_outlined,
                onTap: () =>
                    context.go('/admin/notifications/${b.id}/edit'),
              ),
              AdminRowActionItem(
                label: 'Delete Broadcast',
                icon: Icons.delete_outline,
                isDestructive: true,
                onTap: () => _deleteBroadcast(b),
              ),
            ],
          );

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: badgeSpec.iconBackground,
                  borderRadius: AppSpacing.roundedMd,
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.campaign_outlined,
                  size: 20,
                  color: badgeSpec.iconColor,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          b.title,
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
                            color: statusColors.$1,
                            borderRadius: AppSpacing.roundedFull,
                          ),
                          child: Text(
                            statusColors.$3,
                            style: AppTypography.captionBold.copyWith(
                              color: statusColors.$2,
                            ),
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
                            '${b.channel} · ${_formatEnumLabel(b.audience)}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      b.message,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      b.sentAt != null
                          ? 'Sent ${_formatRelativeTimestamp(b.sentAt!)} · ${b.deliveredCount}/${b.recipientCount} delivered'
                          : (b.scheduledAt != null
                                ? 'Scheduled for ${_fullDateTimeFormat.format(b.scheduledAt!.toLocal())} · Est. ${b.recipientCount} recipients'
                                : 'Saved as draft · ${_formatRelativeTimestamp(b.createdAt)}'),
                      style: AppTypography.caption.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                    if (isCompact) ...[
                      const SizedBox(height: AppSpacing.sm),
                      actions,
                    ],
                  ],
                ),
              ),
              if (!isCompact) ...[
                const SizedBox(width: AppSpacing.md),
                actions,
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildTriggersFeed(
    AsyncValue<List<NotificationTriggerModel>> triggersAsync,
  ) {
    return triggersAsync.when(
      loading: () => _buildListContainer(
        child: const Padding(
          padding: EdgeInsets.all(AppSpacing.xl),
          child: LoadingIndicator(message: 'Loading automated triggers...'),
        ),
      ),
      error: (err, _) => ErrorStateView(
        error: err,
        onRetry: () => ref.invalidate(triggersListProvider),
      ),
      data: (triggers) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TriggerRulesListPanel(
            triggers: triggers,
            pendingEdits: _pendingTriggerEdits,
            onTriggerChanged: (updated) {
              setState(() => _pendingTriggerEdits[updated.id] = updated);
            },
          ),
          if (triggers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppSpacing.roundedLg,
                border: Border.all(color: AppColors.borderSubtle),
                boxShadow: AppSpacing.cardShadow,
              ),
              child: AdminPaginationBar(
                currentPage: 0,
                totalPages: 1,
                totalElements: triggers.length,
                pageSize: triggers.length,
                itemLabel: 'triggers',
                onPageChanged: (_) {},
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _formatEnumLabel(String raw) {
    return raw
        .split('_')
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
  }
}

class _NotificationKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtext;
  final Color subtextColor;
  final IconData icon;

  const _NotificationKpiCard({
    required this.label,
    required this.value,
    required this.subtext,
    required this.subtextColor,
    required this.icon,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(icon, size: 18, color: AppColors.textTertiary),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: AppTypography.displaySmall.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  subtext,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.captionBold.copyWith(
                    color: subtextColor,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TabPillButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabPillButton({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedMd,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.earthBrownDark : AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color: active ? AppColors.earthBrownDark : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: active ? AppColors.cottonWhite : AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _CategoryBadgeSpec {
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final Color pillBackground;
  final Color pillTextColor;
  final Color unreadDotColor;

  const _CategoryBadgeSpec({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.pillBackground,
    required this.pillTextColor,
    required this.unreadDotColor,
  });

  factory _CategoryBadgeSpec.forCategory(String rawCategory) {
    switch (rawCategory.toUpperCase()) {
      case 'INVENTORY':
      case 'RESTOCK':
        return _CategoryBadgeSpec(
          icon: Icons.inventory_2_outlined,
          iconBackground: AppColors.warningLight,
          iconColor: AppColors.warningDark,
          pillBackground: AppColors.warningLight,
          pillTextColor: AppColors.warningDark,
          unreadDotColor: AppColors.errorDark,
        );
      case 'RETURN':
        return _CategoryBadgeSpec(
          icon: Icons.assignment_return_outlined,
          iconBackground: AppColors.errorLight,
          iconColor: AppColors.errorDark,
          pillBackground: AppColors.errorLight,
          pillTextColor: AppColors.errorDark,
          unreadDotColor: AppColors.errorDark,
        );
      case 'PAYMENTS':
        return _CategoryBadgeSpec(
          icon: Icons.account_balance_wallet_outlined,
          iconBackground: AppColors.successLight,
          iconColor: AppColors.successDark,
          pillBackground: AppColors.successLight,
          pillTextColor: AppColors.successDark,
          unreadDotColor: AppColors.earthBrownDark,
        );
      case 'TRACEABILITY':
        return const _CategoryBadgeSpec(
          icon: Icons.account_tree_outlined,
          iconBackground: AppColors.warmCream,
          iconColor: AppColors.earthBrownDark,
          pillBackground: AppColors.warmCream,
          pillTextColor: AppColors.earthBrownDark,
          unreadDotColor: AppColors.earthBrownDark,
        );
      case 'DELIVERIES':
        return _CategoryBadgeSpec(
          icon: Icons.local_shipping_outlined,
          iconBackground: AppColors.warningLight,
          iconColor: AppColors.warningDark,
          pillBackground: AppColors.warningLight,
          pillTextColor: AppColors.warningDark,
          unreadDotColor: AppColors.errorDark,
        );
      default:
        return const _CategoryBadgeSpec(
          icon: Icons.shopping_bag_outlined,
          iconBackground: AppColors.warmCream,
          iconColor: AppColors.earthBrownDark,
          pillBackground: AppColors.warmCream,
          pillTextColor: AppColors.earthBrownDark,
          unreadDotColor: AppColors.earthBrownDark,
        );
    }
  }
}
