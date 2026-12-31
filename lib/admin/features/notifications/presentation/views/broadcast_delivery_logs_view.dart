import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/models/notification_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/providers/notification_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_filter_bar.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_row_actions_menu.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/empty_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class BroadcastDeliveryLogsView extends ConsumerStatefulWidget {
  final int broadcastId;

  const BroadcastDeliveryLogsView({super.key, required this.broadcastId});

  @override
  ConsumerState<BroadcastDeliveryLogsView> createState() =>
      _BroadcastDeliveryLogsViewState();
}

class _BroadcastDeliveryLogsViewState
    extends ConsumerState<BroadcastDeliveryLogsView> {
  static final NumberFormat _countFormat = NumberFormat.decimalPattern();
  static final DateFormat _sentDateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _attemptFormat = DateFormat('dd MMM yyyy, hh:mm a');

  bool _isRetryingAll = false;
  int? _retryingLogId;

  Future<void> _retryAllFailed() async {
    setState(() => _isRetryingAll = true);
    try {
      await ref
          .read(notificationRepositoryProvider)
          .retryFailedLogsForBroadcast(widget.broadcastId);
      ref.invalidate(broadcastDeliveryLogsProvider(widget.broadcastId));
      ref.invalidate(notificationOverviewProvider);
      ref.invalidate(broadcastsListProvider);
      if (mounted) {
        setState(() => _isRetryingAll = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.successDark,
              content: Text('All failed deliveries retried successfully.'),
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isRetryingAll = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Retry failed: $e'),
          ),
        );
      }
    }
  }

  Future<void> _retrySingleLog(NotificationDeliveryLogModel log) async {
    setState(() => _retryingLogId = log.id);
    try {
      await ref.read(notificationRepositoryProvider).retryDeliveryLog(log.id);
      ref.invalidate(broadcastDeliveryLogsProvider(widget.broadcastId));
      ref.invalidate(notificationOverviewProvider);
      ref.invalidate(broadcastsListProvider);
      if (mounted) {
        setState(() => _retryingLogId = null);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.successDark,
              content: Text(
                'Delivery retried for ${log.recipientName} (${_channelLabel(log.channel)}).',
              ),
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _retryingLogId = null);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Retry failed: $e'),
          ),
        );
      }
    }
  }

  String _channelLabel(String raw) {
    switch (raw.toUpperCase()) {
      case 'IN_APP':
        return 'In-App Push';
      case 'EMAIL':
        return 'Email';
      case 'SMS':
        return 'SMS';
      default:
        return raw;
    }
  }

  String _audienceLabel(String raw) {
    return raw
        .split('_')
        .where((p) => p.isNotEmpty)
        .map((p) => '${p[0].toUpperCase()}${p.substring(1).toLowerCase()}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final filter = ref.watch(broadcastLogsFilterProvider(widget.broadcastId));
    final summaryAsync = ref.watch(
      broadcastDeliveryLogsProvider(widget.broadcastId),
    );
    final summary = summaryAsync.asData?.value;

    final sentDate = summary?.sentAt ?? summary?.createdAt;
    final subtitleText = summary != null
        ? 'Channel performance and recipient-level dispatch logs for ${summary.title}'
              '${sentDate != null ? ' (Sent ${_sentDateFormat.format(sentDate.toLocal())})' : ''}.'
        : 'Channel performance and recipient-level dispatch logs.';
    final failedCount = summary?.failedCount ?? 0;

    return AdminLayout(
      title: 'Broadcast Delivery Log & Retries',
      subtitle: subtitleText,
      breadcrumbs: const ['KKV Cotton', 'Notifications', 'Delivery Logs'],
      backLabel: 'Back to Notification Management',
      onBack: () => context.go('/admin/notifications'),
      primaryAction: AppButton(
        text: 'Retry Failed ($failedCount)',
        icon: Icons.refresh,
        isLoading: _isRetryingAll,
        onPressed: (!_isRetryingAll && failedCount > 0)
            ? _retryAllFailed
            : null,
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: summaryAsync.when(
        loading: () => const SizedBox(
          height: 300,
          child: LoadingIndicator(
            message: 'Loading broadcast delivery logs...',
          ),
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(
            broadcastDeliveryLogsProvider(widget.broadcastId),
          ),
        ),
        data: (data) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildKpiRow(data),
            const SizedBox(height: AppSpacing.md),
            _buildChannelsRow(data.channels),
            const SizedBox(height: AppSpacing.md),
            _buildFilterBar(filter),
            const SizedBox(height: AppSpacing.md),
            _buildLogsTable(data.logs),
          ],
        ),
      ),
    );
  }

  Widget _buildKpiRow(BroadcastDeliverySummaryModel data) {
    final cards = [
      _LogKpiCard(
        label: 'Total Recipients',
        value: _countFormat.format(data.totalRecipients),
        subtext: _audienceLabel(data.audience),
        subtextColor: AppColors.textSecondary,
        icon: Icons.people_outline,
      ),
      _LogKpiCard(
        label: 'Delivered',
        value: _countFormat.format(data.deliveredCount),
        subtext: '${data.deliveryRatePercent.toStringAsFixed(1)}% rate',
        subtextColor: AppColors.successDark,
        icon: Icons.check_circle_outline,
      ),
      _LogKpiCard(
        label: 'Opened / Clicked',
        value: _countFormat.format(data.openedCount),
        subtext: '${data.openRatePercent.toStringAsFixed(1)}% open rate',
        subtextColor: AppColors.textSecondary,
        icon: Icons.visibility_outlined,
      ),
      _LogKpiCard(
        label: 'Failed / Bounced',
        value: _countFormat.format(data.failedCount),
        subtext: data.failedCount > 0 ? 'Action needed' : 'All delivered',
        subtextColor: data.failedCount > 0
            ? AppColors.errorDark
            : AppColors.successDark,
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

  Widget _buildChannelsRow(List<ChannelDeliveryMetricModel> channels) {
    final cards = channels.map((metric) {
      final barColor = switch (metric.channel.toUpperCase()) {
        'IN_APP' => AppColors.successDark,
        'EMAIL' => AppColors.earthBrownDark,
        _ => AppColors.warningDark,
      };
      final failSuffix = metric.channel.toUpperCase() == 'EMAIL'
          ? 'bounced'
          : (metric.channel.toUpperCase() == 'SMS' ? 'DND blocked' : 'failed');

      return _ChannelBreakdownCard(
        label: metric.label,
        ratePercent: metric.deliveryRatePercent,
        deliveredCount: metric.deliveredCount,
        failedLabel: '${_countFormat.format(metric.failedCount)} $failSuffix',
        barColor: barColor,
      );
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 780) {
          return Row(
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                if (i > 0) const SizedBox(width: AppSpacing.md),
                Expanded(child: cards[i]),
              ],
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

  Widget _buildFilterBar(BroadcastLogsFilterState filter) {
    return AdminFilterBar(
      wideBreakpoint: 760,
      searchField: AppSearchField(
        hint: 'Search recipient name, email, or phone...',
        initialValue: filter.search,
        onSearch: (val) {
          ref
              .read(broadcastLogsFilterProvider(widget.broadcastId).notifier)
              .state = filter.copyWith(
            search: val,
          );
        },
      ),
      filters: [
        AdminFilterItem(
          desktopWidth: 175,
          child: AppDropdown<String?>(
            value: filter.channel,
            hint: 'All Channels',
            isExpanded: true,
            items: const [
              DropdownMenuItem<String?>(
                value: null,
                child: Text('All Channels', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem<String?>(
                value: 'IN_APP',
                child: Text('In-App Push', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem<String?>(
                value: 'EMAIL',
                child: Text('Email', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem<String?>(
                value: 'SMS',
                child: Text('SMS', overflow: TextOverflow.ellipsis),
              ),
            ],
            onChanged: (val) {
              ref
                  .read(
                    broadcastLogsFilterProvider(widget.broadcastId).notifier,
                  )
                  .state = val == null
                  ? filter.copyWith(clearChannel: true)
                  : filter.copyWith(channel: val);
            },
          ),
        ),
        AdminFilterItem(
          desktopWidth: 175,
          child: AppDropdown<String?>(
            value: filter.status,
            hint: 'All Statuses',
            isExpanded: true,
            items: const [
              DropdownMenuItem<String?>(
                value: null,
                child: Text('All Statuses', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem<String?>(
                value: 'FAILED',
                child: Text('Failed', overflow: TextOverflow.ellipsis),
              ),
              DropdownMenuItem<String?>(
                value: 'DELIVERED',
                child: Text('Delivered', overflow: TextOverflow.ellipsis),
              ),
            ],
            onChanged: (val) {
              ref
                  .read(
                    broadcastLogsFilterProvider(widget.broadcastId).notifier,
                  )
                  .state = val == null
                  ? filter.copyWith(clearStatus: true)
                  : filter.copyWith(status: val);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildLogsTable(List<NotificationDeliveryLogModel> logs) {
    if (logs.isEmpty) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: AppSpacing.roundedLg,
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: AppSpacing.cardShadow,
        ),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: const EmptyStateView(
          title: 'No Delivery Logs Found',
          message:
              'No recipient delivery logs matched the selected channel or status filters.',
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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final tableWidth = constraints.maxWidth < 860
              ? 860.0
              : constraints.maxWidth;
          return SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: tableWidth,
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.lg,
                      vertical: 13,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.surfaceVariant,
                      border: Border(
                        bottom: BorderSide(color: AppColors.borderSubtle),
                      ),
                    ),
                    child: Row(
                      children: const [
                        Expanded(
                          flex: 3,
                          child: _HeaderCell('Recipient'),
                        ),
                        SizedBox(width: 12),
                        SizedBox(width: 115, child: _HeaderCell('Channel')),
                        SizedBox(width: 12),
                        SizedBox(
                          width: 165,
                          child: _HeaderCell('Attempted At'),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          flex: 3,
                          child: _HeaderCell('Status & Reason'),
                        ),
                        SizedBox(width: 12),
                        SizedBox(
                          width: 64,
                          child: Align(
                            alignment: Alignment.center,
                            child: _HeaderCell('Action'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (int i = 0; i < logs.length; i++) ...[
                    if (i > 0)
                      const Divider(height: 1, color: AppColors.borderSubtle),
                    _buildLogRow(logs[i]),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLogRow(NotificationDeliveryLogModel log) {
    final isFailed = log.status.toUpperCase() == 'FAILED';
    final isRetrying = _retryingLogId == log.id;
    final reasonText =
        log.statusReason ??
        (isFailed ? 'Delivery attempt failed' : 'Delivered to recipient');

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.lg,
        vertical: AppSpacing.md,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  log.recipientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  log.recipientContact,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 115,
            child: Text(
              _channelLabel(log.channel),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.deepCharcoal,
              ),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 165,
            child: Text(
              _attemptFormat.format(log.attemptedAt.toLocal()),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Wrap(
              spacing: AppSpacing.sm,
              runSpacing: 4,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isFailed
                        ? AppColors.errorLight
                        : AppColors.successLight,
                    borderRadius: AppSpacing.roundedFull,
                  ),
                  child: Text(
                    isFailed ? 'Failed' : 'Delivered',
                    style: AppTypography.captionBold.copyWith(
                      color: isFailed
                          ? AppColors.errorDark
                          : AppColors.successDark,
                    ),
                  ),
                ),
                Text(
                  reasonText,
                  style: AppTypography.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 64,
            child: Center(
              child: isRetrying
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.earthBrownDark,
                      ),
                    )
                  : AdminRowActionsMenu(
                      items: [
                        AdminRowActionItem(
                          label: 'Retry Delivery',
                          icon: Icons.refresh,
                          enabled: isFailed,
                          onTap: () => _retrySingleLog(log),
                        ),
                        AdminRowActionItem(
                          label: 'View Customer',
                          icon: Icons.visibility_outlined,
                          enabled: log.customerId != null,
                          onTap: () =>
                              context.go('/admin/customers/${log.customerId}'),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  final String title;

  const _HeaderCell(this.title);

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTypography.labelMedium.copyWith(
        color: AppColors.textSecondary,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _LogKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final String subtext;
  final Color subtextColor;
  final IconData icon;

  const _LogKpiCard({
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

class _ChannelBreakdownCard extends StatelessWidget {
  final String label;
  final double ratePercent;
  final int deliveredCount;
  final String failedLabel;
  final Color barColor;

  const _ChannelBreakdownCard({
    required this.label,
    required this.ratePercent,
    required this.deliveredCount,
    required this.failedLabel,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final progress = (ratePercent / 100.0).clamp(0.0, 1.0);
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
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${ratePercent.toStringAsFixed(1)}%',
                style: AppTypography.labelMedium.copyWith(
                  color: barColor,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: AppSpacing.roundedFull,
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: AppColors.warmCream,
              valueColor: AlwaysStoppedAnimation<Color>(barColor),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${NumberFormat.decimalPattern().format(deliveredCount)} delivered',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                failedLabel,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
