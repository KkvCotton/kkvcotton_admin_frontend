import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_metric_card.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/data/models/dashboard_metrics_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/presentation/providers/dashboard_provider.dart';

class DashboardView extends ConsumerWidget {
  const DashboardView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final selectedRange = ref.watch(selectedDateRangeProvider);
    final metricsAsync = ref.watch(dashboardMetricsProvider);
    final salesAsync = ref.watch(salesOverviewProvider);

    return AdminLayout(
      title: 'Store Dashboard',
      subtitle:
          'Real-time sales, order fulfillment, and textile inventory analytics',
      breadcrumbs: const ['KKV Cotton', 'Dashboard'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Filter Toolbar
          _buildToolbar(context, ref, selectedRange),
          const SizedBox(height: AppSpacing.lg),

          // Main Dashboard Body
          metricsAsync.when(
            loading: () => const LoadingIndicator(
              message: 'Retrieving live statistics from backend...',
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.refresh(dashboardMetricsProvider),
            ),
            data: (metrics) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Metric Cards Row
                _buildMetricCards(context, metrics),
                const SizedBox(height: AppSpacing.lg),

                // Charts Section (Sales Overview & Order Distribution)
                _buildChartsSection(context, metrics, salesAsync),
                const SizedBox(height: AppSpacing.lg),

                // Quick Navigation Tiles
                _buildQuickActions(context),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    WidgetRef ref,
    String currentRange,
  ) {
    const ranges = [
      {'key': 'today', 'label': 'Today'},
      {'key': '7days', 'label': 'Last 7 Days'},
      {'key': '30days', 'label': 'Last 30 Days'},
      {'key': 'month', 'label': 'This Month'},
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      size: 16,
                      color: AppColors.earthBrown,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text('Date Range:', style: AppTypography.labelMedium),
                    const SizedBox(width: AppSpacing.sm),
                  ],
                ),
                for (final r in ranges)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: ChoiceChip(
                      label: Text(r['label']!),
                      selected: currentRange == r['key'],
                      onSelected: (selected) {
                        if (selected) {
                          ref.read(selectedDateRangeProvider.notifier).state =
                              r['key']!;
                        }
                      },
                      selectedColor: AppColors.earthBrown,
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: currentRange == r['key']
                            ? Colors.white
                            : AppColors.deepCharcoal,
                      ),
                      backgroundColor: AppColors.warmCream,
                      side: BorderSide(
                        color: currentRange == r['key']
                            ? AppColors.earthBrown
                            : AppColors.border,
                      ),
                    ),
                  ),
              ],
            ),
            AppButton(
              text: 'Refresh Data',
              icon: Icons.refresh,
              variant: AppButtonVariant.outline,
              height: 36,
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacing.md,
                horizontal: AppSpacing.md,
              ),
              onPressed: () {
                ref.invalidate(dashboardMetricsProvider);
                ref.invalidate(salesOverviewProvider);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCards(
    BuildContext context,
    DashboardMetricsModel metrics,
  ) {
    final isDesktop = AppSpacing.isDesktop(context);
    final isTablet = AppSpacing.isTablet(context);

    final crossAxisCount = isDesktop ? 4 : (isTablet ? 2 : 1);

    return GridView.count(
      crossAxisCount: crossAxisCount,
      crossAxisSpacing: AppSpacing.md,
      mainAxisSpacing: AppSpacing.md,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: isDesktop ? 1.7 : (isTablet ? 1.85 : 2.5),
      children: [
        AppMetricCard(
          title: 'Total Revenue',
          value: CurrencyFormatter.format(metrics.totalRevenue),
          subtitle: 'Net processed store revenue',
          icon: Icons.currency_rupee,
          iconColor: AppColors.success,
          iconBackgroundColor: AppColors.successLight,
        ),
        AppMetricCard(
          title: 'Total Orders',
          value: metrics.totalOrders.toString(),
          subtitle:
              '${metrics.pendingOrders} pending • ${metrics.deliveredOrders} delivered',
          icon: Icons.shopping_bag_outlined,
          iconColor: AppColors.info,
          iconBackgroundColor: AppColors.infoLight,
          onTap: () => context.go('/admin/orders'),
        ),
        AppMetricCard(
          title: 'Total Customers',
          value: metrics.totalCustomers.toString(),
          subtitle: '${metrics.activeCustomers} active buyers',
          icon: Icons.people_outline,
          iconColor: AppColors.earthBrown,
          iconBackgroundColor: AppColors.warmCream,
          onTap: () => context.go('/admin/customers'),
        ),
        AppMetricCard(
          title: 'Low Stock Alert',
          value: metrics.lowStockProducts.toString(),
          subtitle: 'Products below threshold',
          icon: Icons.warning_amber_rounded,
          iconColor: AppColors.warning,
          iconBackgroundColor: AppColors.warningLight,
          onTap: () => context.go('/admin/products'),
        ),
      ],
    );
  }

  Widget _buildChartsSection(
    BuildContext context,
    DashboardMetricsModel metrics,
    AsyncValue<List<SalesDataPoint>> salesAsync,
  ) {
    final isDesktop = AppSpacing.isDesktop(context);

    final salesCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Sales Overview', style: AppTypography.headlineSmall),
                    const SizedBox(height: 2),
                    Text(
                      'Revenue trajectory across period',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
                const Icon(Icons.trending_up, color: AppColors.earthBrown),
              ],
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 240,
              child: salesAsync.when(
                loading: () => const LoadingIndicator(),
                error: (err, _) => Center(
                  child: Text(
                    'Sales breakdown API pending',
                    style: AppTypography.bodySmall,
                  ),
                ),
                data: (points) {
                  if (points.isEmpty) {
                    return Center(
                      child: Text(
                        'No revenue events in selected timeframe',
                        style: AppTypography.bodySmall,
                      ),
                    );
                  }

                  final maxAmount = points.fold<double>(
                    0.0,
                    (prev, p) => p.amount > prev ? p.amount : prev,
                  );
                  final effectiveMaxY = maxAmount > 0
                      ? maxAmount * 1.25
                      : 1000.0;
                  final int labelStep = points.length > 7
                      ? (points.length / 5).ceil()
                      : 1;

                  return Padding(
                    padding: const EdgeInsets.only(
                      right: 20,
                      left: 10,
                      top: 16,
                      bottom: 4,
                    ),
                    child: LineChart(
                      LineChartData(
                        minY: 0,
                        maxY: effectiveMaxY,
                        clipData: const FlClipData.none(),
                        gridData: const FlGridData(show: false),
                        lineTouchData: LineTouchData(
                          touchTooltipData: LineTouchTooltipData(
                            getTooltipColor: (_) => AppColors.deepCharcoal,
                            tooltipRoundedRadius: 8,
                            tooltipPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            fitInsideHorizontally: true,
                            fitInsideVertically: true,
                            getTooltipItems: (touchedSpots) {
                              return touchedSpots.map((spot) {
                                final index = spot.x.toInt();
                                final rawLabel =
                                    (index >= 0 && index < points.length)
                                    ? points[index].label
                                    : '';
                                String formattedDate = rawLabel;
                                final parsed = DateTime.tryParse(rawLabel);
                                if (parsed != null) {
                                  const months = [
                                    'Jan',
                                    'Feb',
                                    'Mar',
                                    'Apr',
                                    'May',
                                    'Jun',
                                    'Jul',
                                    'Aug',
                                    'Sep',
                                    'Oct',
                                    'Nov',
                                    'Dec',
                                  ];
                                  formattedDate =
                                      '${parsed.day} ${months[parsed.month - 1]} ${parsed.year}';
                                }
                                return LineTooltipItem(
                                  '$formattedDate\n',
                                  AppTypography.caption.copyWith(
                                    color: AppColors.naturalBeige,
                                    fontWeight: FontWeight.w500,
                                    fontSize: 11,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: CurrencyFormatter.format(spot.y),
                                      style: AppTypography.titleSmall.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                );
                              }).toList();
                            },
                          ),
                        ),
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 32,
                              interval: 1,
                              getTitlesWidget: (val, meta) {
                                final index = val.toInt();
                                if (val != index.toDouble()) {
                                  return const SizedBox();
                                }
                                if (index < 0 || index >= points.length) {
                                  return const SizedBox();
                                }
                                if (index % labelStep != 0 &&
                                    index != points.length - 1) {
                                  return const SizedBox();
                                }

                                final raw = points[index].label;
                                String display = raw;
                                final parsed = DateTime.tryParse(raw);
                                if (parsed != null) {
                                  display = '${parsed.day}/${parsed.month}';
                                } else if (raw.contains('-') &&
                                    raw.length >= 8) {
                                  final parts = raw.split('-');
                                  if (parts.length >= 3) {
                                    display =
                                        '${int.tryParse(parts[2]) ?? parts[2]}/${int.tryParse(parts[1]) ?? parts[1]}';
                                  }
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    display,
                                    style: AppTypography.caption.copyWith(
                                      fontSize: 10,
                                      color: AppColors.textSecondary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          leftTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: [
                              for (int i = 0; i < points.length; i++)
                                FlSpot(i.toDouble(), points[i].amount),
                            ],
                            isCurved: true,
                            color: AppColors.earthBrown,
                            barWidth: 3,
                            dotData: FlDotData(
                              show: true,
                              getDotPainter: (spot, percent, barData, index) {
                                return FlDotCirclePainter(
                                  radius: 4,
                                  color: AppColors.earthBrown,
                                  strokeWidth: 2,
                                  strokeColor: Colors.white,
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );

    final statusCard = Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Order Fulfillment Status',
              style: AppTypography.headlineSmall,
            ),
            const SizedBox(height: 2),
            Text(
              'Distribution of recorded orders',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.xl),
            SizedBox(
              height: 240,
              child: metrics.totalOrders == 0
                  ? Center(
                      child: Text(
                        'No orders recorded yet',
                        style: AppTypography.bodySmall,
                      ),
                    )
                  : PieChart(
                      PieChartData(
                        sectionsSpace: 3,
                        centerSpaceRadius: 40,
                        sections: [
                          PieChartSectionData(
                            color: AppColors.success,
                            value: metrics.deliveredOrders.toDouble(),
                            title: '${metrics.deliveredOrders}',
                            radius: 50,
                            titleStyle: AppTypography.avatarInitials,
                          ),
                          PieChartSectionData(
                            color: AppColors.warning,
                            value: metrics.pendingOrders.toDouble(),
                            title: '${metrics.pendingOrders}',
                            radius: 50,
                            titleStyle: AppTypography.avatarInitials,
                          ),
                          PieChartSectionData(
                            color: AppColors.info,
                            value: metrics.confirmedOrders.toDouble(),
                            title: '${metrics.confirmedOrders}',
                            radius: 50,
                            titleStyle: AppTypography.avatarInitials,
                          ),
                          PieChartSectionData(
                            color: AppColors.error,
                            value: metrics.cancelledOrders.toDouble(),
                            title: '${metrics.cancelledOrders}',
                            radius: 50,
                            titleStyle: AppTypography.avatarInitials,
                          ),
                        ],
                      ),
                    ),
            ),
          ],
        ),
      ),
    );

    if (isDesktop) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 3, child: salesCard),
          const SizedBox(width: AppSpacing.md),
          Expanded(flex: 2, child: statusCard),
        ],
      );
    }

    return Column(
      children: [
        salesCard,
        const SizedBox(height: AppSpacing.md),
        statusCard,
      ],
    );
  }

  Widget _buildQuickActions(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _QuickActionItem(
              icon: Icons.add_box_outlined,
              label: 'Add Product',
              onTap: () => context.go('/admin/products/new'),
            ),
            _QuickActionItem(
              icon: Icons.add_photo_alternate_outlined,
              label: 'Create Banner',
              onTap: () => context.go('/admin/banners/new'),
            ),
            _QuickActionItem(
              icon: Icons.local_shipping_outlined,
              label: 'Assign Delivery',
              onTap: () => context.go('/admin/deliveries'),
            ),
            _QuickActionItem(
              icon: Icons.receipt_long_outlined,
              label: 'Review Payments',
              onTap: () => context.go('/admin/payments'),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedMd,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: AppSpacing.roundedMd,
              ),
              child: Icon(icon, color: AppColors.earthBrown, size: 22),
            ),
            const SizedBox(height: 6),
            Text(label, style: AppTypography.labelMedium),
          ],
        ),
      ),
    );
  }
}
