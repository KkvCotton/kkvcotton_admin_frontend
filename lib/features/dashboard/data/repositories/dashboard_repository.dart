import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/features/dashboard/data/models/dashboard_metrics_model.dart';

abstract class DashboardRepository {
  Future<DashboardMetricsModel> getMetrics({String range = '7days'});
  Future<List<SalesDataPoint>> getSalesOverview({String range = '7days'});
}

class DashboardRepositoryImpl implements DashboardRepository {
  final ApiClient _apiClient;

  DashboardRepositoryImpl(this._apiClient);

  @override
  Future<DashboardMetricsModel> getMetrics({String range = '7days'}) async {
    final response = await _apiClient.get<DashboardMetricsModel>(
      ApiEndpoints.dashboardMetrics,
      queryParameters: {'range': range},
      fromJson: (data) => DashboardMetricsModel.fromJson(data as Map<String, dynamic>),
    );
    return response.data!;
  }

  @override
  Future<List<SalesDataPoint>> getSalesOverview({String range = '7days'}) async {
    final response = await _apiClient.get<List<SalesDataPoint>>(
      ApiEndpoints.dashboardSalesOverview,
      queryParameters: {'range': range},
      fromJson: (data) => (data as List<dynamic>)
          .map((e) => SalesDataPoint.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    return response.data ?? [];
  }
}
