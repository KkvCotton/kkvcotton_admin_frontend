import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/admin/features/audit/data/models/audit_log_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/audit/data/repositories/audit_repository.dart';

class AuditFilterState {
  final String? module;
  final String? action;
  final int page;
  final int size;

  const AuditFilterState({
    this.module,
    this.action,
    this.page = 0,
    this.size = 15,
  });

  AuditFilterState copyWith({
    String? module,
    String? action,
    int? page,
    int? size,
  }) {
    return AuditFilterState(
      module: module ?? this.module,
      action: action ?? this.action,
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final auditFilterProvider = StateProvider<AuditFilterState>((ref) => const AuditFilterState());

final auditLogsProvider = FutureProvider<PagedResponse<AuditLogModel>>((ref) async {
  final repo = ref.watch(auditRepositoryProvider);
  final filter = ref.watch(auditFilterProvider);
  return repo.getAuditLogs(
    module: filter.module,
    action: filter.action,
    page: filter.page,
    size: filter.size,
  );
});
