import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/audit/data/models/audit_log_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';

abstract class AuditRepository {
  Future<PagedResponse<AuditLogModel>> getAuditLogs({
    String? module,
    String? action,
    int? adminUserId,
    int page = 0,
    int size = 15,
  });
}

class AuditRepositoryImpl implements AuditRepository {
  final ApiClient _apiClient;

  AuditRepositoryImpl(this._apiClient);

  @override
  Future<PagedResponse<AuditLogModel>> getAuditLogs({
    String? module,
    String? action,
    int? adminUserId,
    int page = 0,
    int size = 15,
  }) async {
    final params = <String, dynamic>{
      'page': page,
      'size': size,
    };
    if (module != null && module.isNotEmpty) params['module'] = module;
    if (action != null && action.isNotEmpty) params['action'] = action;
    if (adminUserId != null) params['adminUserId'] = adminUserId;

    final response = await _apiClient.getPaged<AuditLogModel>(
      ApiEndpoints.auditLogs,
      queryParameters: params,
      fromJsonItem: (item) => AuditLogModel.fromJson(item as Map<String, dynamic>),
    );
    return response.data ?? PagedResponse.empty();
  }
}

final auditRepositoryProvider = Provider<AuditRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return AuditRepositoryImpl(apiClient);
});
