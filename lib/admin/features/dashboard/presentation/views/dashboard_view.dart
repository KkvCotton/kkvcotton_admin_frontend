import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/data/models/dashboard_metrics_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/utils/report_exporter.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/custom_date_range_picker.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class DashboardView extends ConsumerStatefulWidget {
  const DashboardView({super.key});

  @override
  ConsumerState<DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends ConsumerState<DashboardView> {
  int _catalogTabIndex = 0; // 0 = Top Selling, 1 = Low Stock
  bool _isExporting = false;

  static final NumberFormat _inrInteger = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static final NumberFormat _inrDecimal = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _intFormat = NumberFormat.decimalPattern('en_IN');

  String _formatInr(double amount) {
    if ((amount - amount.roundToDouble()).abs() < 0.005) {
      return _inrInteger.format(amount.round());
    }
    return _inrDecimal.format(amount);
  }

  String _formatCompactInr(double amount) {
    final absVal = amount.abs();
    final sign = amount < 0 ? '-' : '';
    if (absVal >= 10000000) {
      return '$sign₹${(absVal / 10000000).toStringAsFixed(1)}Cr';
    }
    if (absVal >= 100000) {
      return '$sign₹${(absVal / 100000).toStringAsFixed(1)}L';
    }
    if (absVal >= 1000) {
      return '$sign₹${(absVal / 1000).toStringAsFixed(1)}K';
    }
    return _formatInr(amount);
  }

  String _formatWindowLabel(String range, DateTimeRange? customRange) {
    switch (range) {
      case 'today':
        return 'today';
      case '7days':
        return '7-day';
      case '30days':
        return '30-day';
      case 'month':
        return 'current month';
      case 'custom':
        if (customRange != null) {
          final fmt = DateFormat('dd MMM');
          return '${fmt.format(customRange.start)} – ${fmt.format(customRange.end)}';
        }
        return 'custom';
      default:
        return 'selected';
    }
  }

  String _formatPreviousLabel(String range) {
    switch (range) {
      case 'today':
        return 'previous day';
      case '7days':
        return 'previous 7 days';
      case '30days':
        return 'previous 30 days';
      case 'month':
        return 'previous month';
      default:
        return 'previous period';
    }
  }

  Future<void> _pickCustomDateRange() async {
    final current = ref.read(customDateRangeProvider);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final picked = await CustomDateRangePickerDialog.show(
      context,
      firstDate: DateTime(2023, 1, 1),
      lastDate: today,
      initialDateRange:
          current ??
          DateTimeRange(
            start: today.subtract(const Duration(days: 29)),
            end: today,
          ),
    );

    if (picked != null && mounted) {
      ref.read(customDateRangeProvider.notifier).state = picked;
      ref.read(selectedDateRangeProvider.notifier).state = 'custom';
    }
  }

  Future<void> _handleExportReport(
    DashboardMetricsModel metrics,
    List<SalesDataPoint> salesPoints,
    String range,
    DateTimeRange? customRange,
  ) async {
    if (_isExporting) return;
    setState(() => _isExporting = true);

    try {
      final buffer = StringBuffer();
      buffer.writeln('KKV Cotton Admin Dashboard Report');
      buffer.writeln('Generated At,${DateTime.now().toIso8601String()}');
      buffer.writeln('Window,${_formatWindowLabel(range, customRange)}');
      buffer.writeln();
      buffer.writeln('KPI Summary');
      buffer.writeln('Metric,Value');
      buffer.writeln('Net Revenue,${metrics.totalRevenue.toStringAsFixed(2)}');
      buffer.writeln(
        'Gross Revenue,${metrics.grossRevenue.toStringAsFixed(2)}',
      );
      buffer.writeln(
        'Total Refunded,${metrics.totalRefunded.toStringAsFixed(2)}',
      );
      buffer.writeln('Total Orders,${metrics.totalOrders}');
      buffer.writeln('Pending Orders,${metrics.pendingOrders}');
      buffer.writeln('Confirmed Orders,${metrics.confirmedOrders}');
      buffer.writeln('Delivered Orders,${metrics.deliveredOrders}');
      buffer.writeln('Cancelled Orders,${metrics.cancelledOrders}');
      buffer.writeln('Active Customers,${metrics.activeCustomers}');
      buffer.writeln('Total Customers,${metrics.totalCustomers}');
      buffer.writeln('Total SKUs,${metrics.totalProducts}');
      buffer.writeln('Active Categories,${metrics.activeCategories}');
      buffer.writeln('Low Stock SKUs,${metrics.lowStockProducts}');
      buffer.writeln(
        'Captured Payments,${metrics.capturedPaymentsAmount.toStringAsFixed(2)}',
      );
      buffer.writeln(
        'Pending Payments,${metrics.pendingPaymentsAmount.toStringAsFixed(2)}',
      );
      buffer.writeln('Pending Deliveries,${metrics.pendingDeliveries}');
      buffer.writeln('Completed Deliveries,${metrics.completedDeliveries}');
      buffer.writeln(
        'On-Time Delivery Rate,${metrics.onTimeDeliveryRate != null ? '${metrics.onTimeDeliveryRate!.toStringAsFixed(1)}%' : 'N/A'}',
      );
      buffer.writeln();
      buffer.writeln('Sales Overview');
      buffer.writeln('Date,Orders,Revenue');
      for (final point in salesPoints) {
        buffer.writeln(
          '${point.label},${point.orderCount},${point.amount.toStringAsFixed(2)}',
        );
      }
      buffer.writeln();
      buffer.writeln('Recent Orders');
      buffer.writeln('Order Number,Customer,Total,Payment Status,Order Status');
      for (final order in metrics.recentOrders) {
        final safeName = order.customerName.replaceAll(',', ' ');
        buffer.writeln(
          '#${order.orderNumber},$safeName,${order.totalAmount.toStringAsFixed(2)},${order.paymentStatus},${order.orderStatus}',
        );
      }
      buffer.writeln();
      buffer.writeln('Top Selling Products');
      buffer.writeln('Product Name,SKU,Units Sold,Revenue');
      for (final product in metrics.topSellingProducts) {
        final safeTitle = product.productName.replaceAll(',', ' ');
        buffer.writeln(
          '$safeTitle,${product.sku},${product.unitsSold},${product.totalRevenue.toStringAsFixed(2)}',
        );
      }

      final dateTag = DateFormat('yyyyMMdd_HHmm').format(DateTime.now());
      final resultMessage = await exportCsvReport(
        'kkv_cotton_dashboard_$dateTag.csv',
        buffer.toString(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(resultMessage),
            backgroundColor: AppColors.deepCharcoal,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final selectedRange = ref.watch(selectedDateRangeProvider);
    final customRange = ref.watch(customDateRangeProvider);
    final metricsAsync = ref.watch(dashboardMetricsProvider);
    final salesAsync = ref.watch(salesOverviewProvider);

    return AdminLayout(
      title: 'Dashboard',
      subtitle: 'Live overview of KKV Cotton storefront orders, inventory levels, Razorpay settlements, and delivery operations.',
      breadcrumbs: const ['KKV Cotton', 'Dashboard'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      primaryAction: _buildHeaderControls(
        selectedRange: selectedRange,
        customRange: customRange,
        metrics: metricsAsync.valueOrNull,
        salesPoints: salesAsync.valueOrNull ?? const [],
      ),
      child: metricsAsync.when(
        loading: () => const LoadingIndicator(
          message: 'Retrieving live statistics from backend...',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () {
            ref.invalidate(dashboardMetricsProvider);
            ref.invalidate(salesOverviewProvider);
          },
        ),
        data: (metrics) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopMetricCards(context, metrics, selectedRange),
            const SizedBox(height: AppSpacing.md),
            _buildOperationalSummaryRow(context, metrics),
            const SizedBox(height: AppSpacing.md),
            _buildAnalyticsRow(
              context,
              metrics,
              salesAsync,
              selectedRange,
              customRange,
            ),
            const SizedBox(height: AppSpacing.md),
            _buildBottomTablesRow(context, metrics),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderControls({
    required String selectedRange,
    required DateTimeRange? customRange,
    required DashboardMetricsModel? metrics,
    required List<SalesDataPoint> salesPoints,
  }) {
    String selectedLabel;
    switch (selectedRange) {
      case 'today':
        selectedLabel = 'Today';
      case '7days':
        selectedLabel = 'Last 7 days';
      case '30days':
        selectedLabel = 'Last 30 days';
      case 'month':
        selectedLabel = 'This month';
      case 'custom':
        if (customRange != null) {
          final fmt = DateFormat('dd MMM');
          selectedLabel =
              '${fmt.format(customRange.start)} - ${fmt.format(customRange.end)}';
        } else {
          selectedLabel = 'Custom Range';
        }
      default:
        selectedLabel = 'Last 30 days';
    }

    const presets = [
      ('today', 'Today'),
      ('7days', 'Last 7 days'),
      ('30days', 'Last 30 days'),
      ('month', 'This month'),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        PopupMenuButton<String>(
          tooltip: 'Select date range',
          offset: const Offset(0, 44),
          color: AppColors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppSpacing.roundedMd,
            side: const BorderSide(color: AppColors.borderSubtle),
          ),
          onSelected: (value) {
            if (value == 'custom') {
              _pickCustomDateRange();
            } else {
              ref.read(selectedDateRangeProvider.notifier).state = value;
            }
          },
          itemBuilder: (_) => [
            for (final (key, label) in presets)
              PopupMenuItem<String>(
                value: key,
                child: Row(
                  children: [
                    Icon(
                      selectedRange == key
                          ? Icons.check_rounded
                          : Icons.circle_outlined,
                      size: 16,
                      color: selectedRange == key
                          ? AppColors.earthBrownDark
                          : Colors.transparent,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      label,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: selectedRange == key
                            ? FontWeight.w600
                            : FontWeight.w500,
                        color: AppColors.deepCharcoal,
                      ),
                    ),
                  ],
                ),
              ),
            const PopupMenuDivider(),
            PopupMenuItem<String>(
              value: 'custom',
              child: Row(
                children: [
                  Icon(
                    Icons.date_range_outlined,
                    size: 16,
                    color: selectedRange == 'custom'
                        ? AppColors.earthBrownDark
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Custom Range...',
                    style: AppTypography.bodySmall.copyWith(
                      fontWeight: selectedRange == 'custom'
                          ? FontWeight.w600
                          : FontWeight.w500,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ],
              ),
            ),
          ],
          child: Container(
            height: 42,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  size: 15,
                  color: AppColors.deepCharcoal,
                ),
                const SizedBox(width: 8),
                Text(
                  selectedLabel,
                  style: AppTypography.searchSmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                const Icon(
                  Icons.keyboard_arrow_down,
                  size: 18,
                  color: AppColors.textSecondary,
                ),
              ],
            ),
          ),
        ),
        ElevatedButton.icon(
          onPressed: metrics == null || _isExporting
              ? null
              : () => _handleExportReport(
                  metrics,
                  salesPoints,
                  selectedRange,
                  customRange,
                ),
          icon: _isExporting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.download_outlined, size: 16),
          label: Text(_isExporting ? 'Exporting...' : 'Export Report'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.earthBrownDark,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            textStyle: AppTypography.labelMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
          ),
        ),
      ],
    );
  }

  Widget _buildTopMetricCards(
    BuildContext context,
    DashboardMetricsModel metrics,
    String selectedRange,
  ) {
    String revenueSubtitle;
    Color revenueSubtitleColor = AppColors.textTertiary;
    if (metrics.revenueChangePercent != null) {
      final pct = metrics.revenueChangePercent!;
      final sign = pct >= 0 ? '+' : '';
      revenueSubtitle =
          '$sign${pct.toStringAsFixed(1)}% vs ${_formatPreviousLabel(selectedRange)}';
      revenueSubtitleColor = pct >= 0 ? AppColors.success : AppColors.error;
    } else {
      revenueSubtitle = 'Gross ${_formatInr(metrics.grossRevenue)}';
    }

    final cards = [
      _TopKpiCard(
        title: 'Total Revenue',
        value: _formatInr(metrics.totalRevenue),
        subtitle: revenueSubtitle,
        subtitleColor: revenueSubtitleColor,
        icon: Icons.account_balance_wallet_outlined,
        onTap: () => context.go('/admin/payments'),
      ),
      _TopKpiCard(
        title: 'Total Orders',
        value: _intFormat.format(metrics.totalOrders),
        subtitle:
            '${_intFormat.format(metrics.pendingOrders)} Pending • ${_intFormat.format(metrics.deliveredOrders)} Delivered',
        icon: Icons.shopping_bag_outlined,
        onTap: () => context.go('/admin/orders'),
      ),
      _TopKpiCard(
        title: 'Active Customers',
        value: _intFormat.format(metrics.activeCustomers),
        subtitle:
            '${_intFormat.format(metrics.totalCustomers)} total registered',
        icon: Icons.group_outlined,
        onTap: () => context.go('/admin/customers'),
      ),
      _TopKpiCard(
        title: 'Catalog & Stock',
        value: '${_intFormat.format(metrics.totalProducts)} SKUs',
        subtitle:
            '${metrics.activeCategories} Categories • ${metrics.lowStockProducts} Low-stock',
        icon: Icons.inventory_2_outlined,
        onTap: () => context.go('/admin/products'),
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 990 ? 4 : (width >= 560 ? 2 : 1);
        const spacing = AppSpacing.md;

        if (columns == 1) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (int i = 0; i < cards.length; i++) ...[
                cards[i],
                if (i < cards.length - 1) const SizedBox(height: spacing),
              ],
            ],
          );
        }

        final rows = <Widget>[];
        for (int i = 0; i < cards.length; i += columns) {
          final rowCards = cards.skip(i).take(columns).toList();
          rows.add(
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int j = 0; j < rowCards.length; j++) ...[
                    Expanded(child: rowCards[j]),
                    if (j < rowCards.length - 1) const SizedBox(width: spacing),
                  ],
                ],
              ),
            ),
          );
          if (i + columns < cards.length) {
            rows.add(const SizedBox(height: spacing));
          }
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: rows,
        );
      },
    );
  }

  Widget _buildOperationalSummaryRow(
    BuildContext context,
    DashboardMetricsModel metrics,
  ) {
    final paymentCard = _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Payment Summary',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: AppSpacing.roundedFull,
                ),
                child: Text(
                  'Synced',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Captured',
                  value: _formatCompactInr(metrics.capturedPaymentsAmount),
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Pending',
                  value: _formatCompactInr(metrics.pendingPaymentsAmount),
                  valueColor: AppColors.warningDark,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Refunded',
                  value: _formatCompactInr(metrics.totalRefunded),
                  valueColor: AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final deliveryCard = _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Delivery Performance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.local_shipping_outlined,
                size: 18,
                color: AppColors.textTertiary,
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Pending',
                  value: _intFormat.format(metrics.pendingDeliveries),
                  valueColor: AppColors.warningDark,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Completed',
                  value: _intFormat.format(metrics.completedDeliveries),
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'On-Time',
                  value: metrics.onTimeDeliveryRate != null
                      ? '${metrics.onTimeDeliveryRate!.toStringAsFixed(1)}%'
                      : '—',
                  valueColor: metrics.onTimeDeliveryRate != null
                      ? AppColors.success
                      : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final pipelineCard = _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Order Pipeline',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: () => context.go('/admin/orders'),
                borderRadius: AppSpacing.roundedSm,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 2,
                  ),
                  child: Text(
                    'View All',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.earthBrown,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _MiniStat(
                  label: 'Pending',
                  value: _intFormat.format(metrics.pendingOrders),
                  valueColor: AppColors.warningDark,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Confirmed',
                  value: _intFormat.format(metrics.confirmedOrders),
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Delivered',
                  value: _intFormat.format(metrics.deliveredOrders),
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Cancelled',
                  value: _intFormat.format(metrics.cancelledOrders),
                  valueColor: AppColors.error,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 990) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: paymentCard),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: deliveryCard),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: pipelineCard),
              ],
            ),
          );
        }
        if (constraints.maxWidth >= 640) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: paymentCard),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: deliveryCard),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              pipelineCard,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            paymentCard,
            const SizedBox(height: AppSpacing.md),
            deliveryCard,
            const SizedBox(height: AppSpacing.md),
            pipelineCard,
          ],
        );
      },
    );
  }

  Widget _buildAnalyticsRow(
    BuildContext context,
    DashboardMetricsModel metrics,
    AsyncValue<List<SalesDataPoint>> salesAsync,
    String selectedRange,
    DateTimeRange? customRange,
  ) {
    final salesCard = _DashboardCard(
      child: salesAsync.when(
        loading: () => const SizedBox(
          height: 290,
          child: LoadingIndicator(message: 'Loading sales trend...'),
        ),
        error: (_, _) => SizedBox(
          height: 290,
          child: Center(
            child: Text(
              'Unable to load sales analytics',
              style: AppTypography.bodySmall,
            ),
          ),
        ),
        data: (points) {
          final totalWindowRevenue = points.fold<double>(
            0.0,
            (sum, p) => sum + p.amount,
          );
          final avgDaily = points.isNotEmpty
              ? totalWindowRevenue / points.length
              : 0.0;
          final buckets = _bucketSalesPoints(points, maxBars: 10);
          final hasRevenue = buckets.any((b) => b.amount > 0);
          final maxY = buckets.fold<double>(
            0.0,
            (prev, b) => b.amount > prev ? b.amount : prev,
          );
          final effectiveMaxY = maxY > 0 ? maxY * 1.18 : 100.0;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.start,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sales Overview',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.deepCharcoal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Net captured revenue across the selected ${_formatWindowLabel(selectedRange, customRange)} window',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Avg. ${_formatInr(avgDaily)} / day',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                height: AppSpacing.isMobile(context) ? 200 : 230,
                child: !hasRevenue
                    ? Center(
                        child: Text(
                          'No captured revenue recorded in this timeframe',
                          style: AppTypography.bodySmall,
                        ),
                      )
                    : BarChart(
                        BarChartData(
                          maxY: effectiveMaxY,
                          minY: 0,
                          alignment: BarChartAlignment.spaceBetween,
                          gridData: const FlGridData(show: false),
                          borderData: FlBorderData(show: false),
                          barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                              getTooltipColor: (_) => AppColors.deepCharcoal,
                              tooltipRoundedRadius: 8,
                              tooltipPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              fitInsideHorizontally: true,
                              fitInsideVertically: true,
                              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                                final bucket = buckets[group.x];
                                return BarTooltipItem(
                                  '${bucket.tooltipTitle}\n',
                                  AppTypography.caption.copyWith(
                                    color: AppColors.naturalBeige,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  children: [
                                    TextSpan(
                                      text:
                                          '${_formatInr(bucket.amount)} • ${bucket.orderCount} orders',
                                      style: AppTypography.labelMedium.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 28,
                                getTitlesWidget: (val, meta) {
                                  final idx = val.toInt();
                                  if (val != idx.toDouble() ||
                                      idx < 0 ||
                                      idx >= buckets.length) {
                                    return const SizedBox.shrink();
                                  }
                                  final step = buckets.length > 6
                                      ? (buckets.length / 5).ceil()
                                      : 1;
                                  final showLabel =
                                      idx == 0 ||
                                      idx == buckets.length - 1 ||
                                      idx % step == 0;
                                  if (!showLabel) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 10),
                                    child: Text(
                                      buckets[idx].axisLabel,
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barGroups: [
                            for (int i = 0; i < buckets.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: buckets[i].amount,
                                    width: buckets.length <= 7
                                        ? 32
                                        : (buckets.length <= 10 ? 28 : 16),
                                    color: i.isEven
                                        ? AppColors.chartTrack
                                        : AppColors.earthBrownDark,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(6),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );

    final totalOrders = metrics.totalOrders;
    final distributionRows = [
      _DistributionRowData(
        label: 'Delivered',
        count: metrics.deliveredOrders,
        color: AppColors.successDark,
      ),
      _DistributionRowData(
        label: 'Confirmed & Packed',
        count: metrics.inProgressOrders,
        color: AppColors.earthBrownDark,
      ),
      _DistributionRowData(
        label: 'Pending Verification',
        count: metrics.pendingOrders,
        color: AppColors.warningDark,
      ),
      _DistributionRowData(
        label: 'Cancelled / Refunded',
        count: metrics.cancelledOrders,
        color: AppColors.errorDark,
      ),
    ];

    final distributionCard = _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Status Distribution',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Orders & Razorpay payment breakdown',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 28),
          for (int i = 0; i < distributionRows.length; i++) ...[
            _StatusProgressRow(
              data: distributionRows[i],
              total: totalOrders,
              intFormat: _intFormat,
            ),
            if (i < distributionRows.length - 1) const SizedBox(height: 20),
          ],
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 3, child: salesCard),
                const SizedBox(width: AppSpacing.md),
                Expanded(flex: 2, child: distributionCard),
              ],
            ),
          );
        }
        return Column(
          children: [
            salesCard,
            const SizedBox(height: AppSpacing.md),
            distributionCard,
          ],
        );
      },
    );
  }

  Widget _buildBottomTablesRow(
    BuildContext context,
    DashboardMetricsModel metrics,
  ) {
    final visibleOrders = metrics.recentOrders.take(5).toList();

    Widget buildRecentOrdersCard(double availableCardWidth) {
      final tableWidth = availableCardWidth > 580 ? availableCardWidth : 580.0;
      return _DashboardCard(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Recent Orders',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.deepCharcoal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Latest customer transactions synced from backend',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: () => context.go('/admin/orders'),
                    borderRadius: AppSpacing.roundedSm,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      child: Text(
                        'Manage Orders',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.earthBrown,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (visibleOrders.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.xl,
                ),
                child: Center(
                  child: Text(
                    'No customer orders recorded yet.',
                    style: AppTypography.bodySmall,
                  ),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        color: AppColors.warmCream.withValues(alpha: 0.65),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 115,
                              child: Text(
                                'Order',
                                style: AppTypography.tableHeader,
                              ),
                            ),
                            Expanded(
                              flex: 150,
                              child: Text(
                                'Customer',
                                style: AppTypography.tableHeader,
                              ),
                            ),
                            Expanded(
                              flex: 90,
                              child: Text(
                                'Total',
                                style: AppTypography.tableHeader,
                              ),
                            ),
                            Expanded(
                              flex: 110,
                              child: Text(
                                'Payment',
                                style: AppTypography.tableHeader,
                              ),
                            ),
                            Expanded(
                              flex: 115,
                              child: Text(
                                'Status',
                                style: AppTypography.tableHeader,
                              ),
                            ),
                          ],
                        ),
                      ),
                      for (int i = 0; i < visibleOrders.length; i++) ...[
                        InkWell(
                          onTap: () => context.go(
                            '/admin/orders/${visibleOrders[i].orderId}',
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.lg,
                              vertical: 13,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 115,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      '#${visibleOrders[i].orderNumber}',
                                      style: AppTypography.tableCellBold,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 150,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      visibleOrders[i].customerName,
                                      style: AppTypography.tableCell,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 90,
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 8),
                                    child: Text(
                                      _formatInr(visibleOrders[i].totalAmount),
                                      style: AppTypography.tableCellBold,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 110,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: _buildPaymentPill(
                                      visibleOrders[i].paymentStatus,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 115,
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: _buildOrderStatusPill(
                                      visibleOrders[i].orderStatus,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (i < visibleOrders.length - 1)
                          const Divider(
                            height: 1,
                            color: AppColors.borderSubtle,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
    }

    final catalogPulseCard = _DashboardCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                Text(
                  'Catalog Pulse',
                  style: AppTypography.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream.withValues(alpha: 0.75),
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _CatalogToggleChip(
                          label: 'Top Selling',
                          selected: _catalogTabIndex == 0,
                          onTap: () => setState(() => _catalogTabIndex = 0),
                        ),
                        _CatalogToggleChip(
                          label: 'Low Stock (${metrics.lowStockProducts})',
                          selected: _catalogTabIndex == 1,
                          onTap: () => setState(() => _catalogTabIndex = 1),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.borderSubtle),
          if (_catalogTabIndex == 0)
            _buildTopSellingList(metrics.topSellingProducts)
          else
            _buildLowStockList(context, metrics.lowStockProductItems),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 960) {
          final leftCardWidth =
              ((constraints.maxWidth - AppSpacing.md) * 3 / 5) - 2;
          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(flex: 3, child: buildRecentOrdersCard(leftCardWidth)),
                const SizedBox(width: AppSpacing.md),
                Expanded(flex: 2, child: catalogPulseCard),
              ],
            ),
          );
        }
        return Column(
          children: [
            buildRecentOrdersCard(constraints.maxWidth - 2),
            const SizedBox(height: AppSpacing.md),
            catalogPulseCard,
          ],
        );
      },
    );
  }

  Widget _buildTopSellingList(List<TopSellingProductItem> items) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(
          child: Text(
            'No completed product sales recorded yet.',
            style: AppTypography.bodySmall,
          ),
        ),
      );
    }

    final displayItems = items.take(4).toList();
    return Column(
      children: [
        for (int i = 0; i < displayItems.length; i++) ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayItems[i].productName,
                        style: AppTypography.tableCellBold,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'SKU: ${displayItems[i].sku} • ${_intFormat.format(displayItems[i].unitsSold)} units sold',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  _formatInr(displayItems[i].totalRevenue),
                  style: AppTypography.tableCellBold.copyWith(
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ],
            ),
          ),
          if (i < displayItems.length - 1)
            const Divider(height: 1, color: AppColors.borderSubtle),
        ],
      ],
    );
  }

  Widget _buildLowStockList(
    BuildContext context,
    List<LowStockProductItem> items,
  ) {
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
        child: Center(
          child: Text(
            'All active products are sufficiently stocked.',
            style: AppTypography.bodySmall,
          ),
        ),
      );
    }

    return Column(
      children: [
        for (int i = 0; i < items.length; i++) ...[
          InkWell(
            onTap: () =>
                context.go('/admin/products/${items[i].productId}/edit'),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          items[i].productName,
                          style: AppTypography.tableCellBold,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'SKU: ${items[i].sku} • Threshold: ${items[i].lowStockThreshold}',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  _StatusPill(
                    label: '${items[i].stockQuantity} left',
                    bgColor: items[i].stockQuantity <= 0
                        ? AppColors.errorLight
                        : AppColors.warningLight,
                    textColor: items[i].stockQuantity <= 0
                        ? AppColors.error
                        : AppColors.warning,
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => context.go(
                      '/admin/products/${items[i].productId}/restock',
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      side: const BorderSide(color: AppColors.border),
                      foregroundColor: AppColors.earthBrown,
                      textStyle: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedSm,
                      ),
                    ),
                    child: const Text('Restock'),
                  ),
                ],
              ),
            ),
          ),
          if (i < items.length - 1)
            const Divider(height: 1, color: AppColors.borderSubtle),
        ],
      ],
    );
  }

  Widget _buildPaymentPill(String rawStatus) {
    final normalized = rawStatus.toUpperCase();
    switch (normalized) {
      case 'PAID':
      case 'CAPTURED':
        return const _StatusPill(
          label: 'Captured',
          bgColor: AppColors.successLight,
          textColor: AppColors.success,
        );
      case 'REFUNDED':
      case 'PARTIALLY_REFUNDED':
        return const _StatusPill(
          label: 'Refunded',
          bgColor: AppColors.errorLight,
          textColor: AppColors.error,
        );
      case 'FAILED':
        return const _StatusPill(
          label: 'Failed',
          bgColor: AppColors.errorLight,
          textColor: AppColors.error,
        );
      default:
        return const _StatusPill(
          label: 'Pending',
          bgColor: AppColors.warningLight,
          textColor: AppColors.warningDark,
        );
    }
  }

  Widget _buildOrderStatusPill(String rawStatus) {
    final normalized = rawStatus.toUpperCase();
    switch (normalized) {
      case 'DELIVERED':
        return const _StatusPill(
          label: 'Delivered',
          bgColor: AppColors.successLight,
          textColor: AppColors.success,
        );
      case 'CONFIRMED':
      case 'PROCESSING':
      case 'PACKED':
      case 'SHIPPED':
      case 'OUT_FOR_DELIVERY':
        final label = normalized == 'OUT_FOR_DELIVERY'
            ? 'Out for Delivery'
            : '${normalized[0]}${normalized.substring(1).toLowerCase()}';
        return _StatusPill(
          label: label,
          bgColor: AppColors.warmCream,
          textColor: AppColors.earthBrown,
        );
      case 'CANCELLED':
        return const _StatusPill(
          label: 'Cancelled',
          bgColor: AppColors.errorLight,
          textColor: AppColors.error,
        );
      default:
        return const _StatusPill(
          label: 'Pending',
          bgColor: AppColors.warningLight,
          textColor: AppColors.warningDark,
        );
    }
  }

  List<_SalesBarBucket> _bucketSalesPoints(
    List<SalesDataPoint> points, {
    int maxBars = 10,
  }) {
    if (points.isEmpty) return [];

    String formatAxis(String raw) {
      final dt = DateTime.tryParse(raw);
      if (dt != null) return DateFormat('dd MMM').format(dt);
      return raw;
    }

    if (points.length <= maxBars) {
      return points
          .map(
            (p) => _SalesBarBucket(
              axisLabel: formatAxis(p.label),
              tooltipTitle: formatAxis(p.label),
              amount: p.amount,
              orderCount: p.orderCount,
            ),
          )
          .toList();
    }

    final bucketSize = (points.length / maxBars).ceil();
    final buckets = <_SalesBarBucket>[];
    for (int i = 0; i < points.length; i += bucketSize) {
      final end = (i + bucketSize < points.length)
          ? i + bucketSize
          : points.length;
      final slice = points.sublist(i, end);
      final sumAmount = slice.fold<double>(0.0, (acc, p) => acc + p.amount);
      final sumOrders = slice.fold<int>(0, (acc, p) => acc + p.orderCount);
      final startLabel = formatAxis(slice.first.label);
      final endLabel = formatAxis(slice.last.label);
      buckets.add(
        _SalesBarBucket(
          axisLabel: startLabel,
          tooltipTitle: startLabel == endLabel
              ? startLabel
              : '$startLabel – $endLabel',
          amount: sumAmount,
          orderCount: sumOrders,
        ),
      );
    }
    return buckets;
  }
}

class _DashboardCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _DashboardCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: child,
    );
  }
}

class _TopKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color? subtitleColor;
  final IconData icon;
  final VoidCallback? onTap;

  const _TopKpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    this.subtitleColor,
    required this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceCard,
      borderRadius: AppSpacing.roundedLg,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.roundedLg,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: AppSpacing.roundedLg,
            border: Border.all(color: AppColors.borderSubtle),
            boxShadow: AppSpacing.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Icon(icon, size: 18, color: AppColors.textTertiary),
                ],
              ),
              const SizedBox(height: 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: AppTypography.displayLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                style: AppTypography.tableCellBold.copyWith(
                  color: subtitleColor ?? AppColors.textTertiary,
                  fontWeight: FontWeight.w400,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _MiniStat({required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: AppTypography.tableCellSecondary.copyWith(
                color: AppColors.textTertiary,
              ),
              maxLines: 1,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: AppTypography.headlineSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: valueColor ?? AppColors.deepCharcoal,
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusProgressRow extends StatelessWidget {
  final _DistributionRowData data;
  final int total;
  final NumberFormat intFormat;

  const _StatusProgressRow({
    required this.data,
    required this.total,
    required this.intFormat,
  });

  @override
  Widget build(BuildContext context) {
    final ratio = total > 0 ? (data.count / total).clamp(0.0, 1.0) : 0.0;
    final pctText = (ratio * 100).toStringAsFixed(1);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                data.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$pctText% (${intFormat.format(data.count)})',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: AppSpacing.roundedFull,
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 7,
            backgroundColor: AppColors.warmCream,
            valueColor: AlwaysStoppedAnimation<Color>(data.color),
          ),
        ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _StatusPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        label,
        style: AppTypography.labelMedium.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _CatalogToggleChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CatalogToggleChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedSm,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.surface : Colors.transparent,
          borderRadius: AppSpacing.roundedSm,
          boxShadow: selected ? AppSpacing.cardShadow : null,
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: selected ? AppColors.deepCharcoal : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _SalesBarBucket {
  final String axisLabel;
  final String tooltipTitle;
  final double amount;
  final int orderCount;

  const _SalesBarBucket({
    required this.axisLabel,
    required this.tooltipTitle,
    required this.amount,
    required this.orderCount,
  });
}

class _DistributionRowData {
  final String label;
  final int count;
  final Color color;

  const _DistributionRowData({
    required this.label,
    required this.count,
    required this.color,
  });
}
