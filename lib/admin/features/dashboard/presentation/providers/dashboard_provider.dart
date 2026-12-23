import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/data/models/dashboard_metrics_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/data/repositories/dashboard_repository.dart';

final dashboardRepositoryProvider = Provider<DashboardRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return DashboardRepositoryImpl(apiClient);
});

final selectedDateRangeProvider = StateProvider<String>((ref) => '30days');

final customDateRangeProvider = StateProvider<DateTimeRange?>((ref) => null);

final dashboardMetricsProvider =
    FutureProvider.autoDispose<DashboardMetricsModel>((ref) async {
  final repo = ref.watch(dashboardRepositoryProvider);
  final range = ref.watch(selectedDateRangeProvider);
  final customRange = ref.watch(customDateRangeProvider);
  return repo.getMetrics(
    range: range,
    startDate: customRange?.start,
    endDate: customRange?.end,
  );
});

final salesOverviewProvider =
    FutureProvider.autoDispose<List<SalesDataPoint>>((ref) async {
  final repo = ref.watch(dashboardRepositoryProvider);
  final range = ref.watch(selectedDateRangeProvider);
  final customRange = ref.watch(customDateRangeProvider);
  return repo.getSalesOverview(
    range: range,
    startDate: customRange?.start,
    endDate: customRange?.end,
  );
});
