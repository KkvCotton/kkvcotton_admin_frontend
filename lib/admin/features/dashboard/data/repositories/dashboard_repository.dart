import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/data/models/dashboard_metrics_model.dart';

abstract class DashboardRepository {
  Future<DashboardMetricsModel> getMetrics({
    String range = 'LAST_30_DAYS',
    DateTime? startDate,
    DateTime? endDate,
  });
  Future<List<SalesDataPoint>> getSalesOverview({
    String range = 'LAST_30_DAYS',
    DateTime? startDate,
    DateTime? endDate,
  });
}

class DashboardRepositoryImpl implements DashboardRepository {
  final ApiClient _apiClient;

  DashboardRepositoryImpl(this._apiClient);

  String _normalizeFilter(String range) {
    final lower = range.toLowerCase().replaceAll('-', '_').replaceAll(' ', '_');
    switch (lower) {
      case 'today':
        return 'TODAY';
      case '7days':
      case 'last_7_days':
        return 'LAST_7_DAYS';
      case '30days':
      case 'last_30_days':
        return 'LAST_30_DAYS';
      case 'this_month':
      case 'month':
        return 'THIS_MONTH';
      case 'custom':
        return 'CUSTOM';
      default:
        return range.toUpperCase();
    }
  }

  Map<String, dynamic> _buildQueryParams(
    String range,
    DateTime? startDate,
    DateTime? endDate,
  ) {
    final filter = _normalizeFilter(range);
    final params = <String, dynamic>{'filter': filter};
    if (filter == 'CUSTOM' && startDate != null && endDate != null) {
      final startUtc = DateTime.utc(startDate.year, startDate.month, startDate.day, 0, 0, 0);
      final endUtc = DateTime.utc(endDate.year, endDate.month, endDate.day, 23, 59, 59);
      params['startDate'] = startUtc.toIso8601String();
      params['endDate'] = endUtc.toIso8601String();
    }
    return params;
  }

  @override
  Future<DashboardMetricsModel> getMetrics({
    String range = 'LAST_30_DAYS',
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _apiClient.get<DashboardMetricsModel>(
      ApiEndpoints.dashboardOverview,
      queryParameters: _buildQueryParams(range, startDate, endDate),
      fromJson: (data) =>
          DashboardMetricsModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<List<SalesDataPoint>> getSalesOverview({
    String range = 'LAST_30_DAYS',
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final response = await _apiClient.get<List<SalesDataPoint>>(
      ApiEndpoints.dashboardSalesAnalytics,
      queryParameters: _buildQueryParams(range, startDate, endDate),
      fromJson: (data) {
        if (data is Map && data.containsKey('trend')) {
          return (data['trend'] as List<dynamic>)
              .map((e) => SalesDataPoint.fromJson(e as Map<String, dynamic>))
              .toList();
        } else if (data is List) {
          return data
              .map((e) => SalesDataPoint.fromJson(e as Map<String, dynamic>))
              .toList();
        }
        return [];
      },
    );
    return response.data ?? [];
  }
}
