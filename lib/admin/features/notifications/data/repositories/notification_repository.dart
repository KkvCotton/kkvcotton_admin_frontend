import 'dart:typed_data';

import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/models/notification_model.dart';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_client.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';

abstract class NotificationRepository {
  Future<NotificationOverviewModel> getOverview();

  Future<List<AdminAlertModel>> getAdminAlerts({
    String? search,
    String? category,
    String? status,
  });

  Future<void> markAlertRead(String alertKey);

  Future<void> markAllAlertsRead();

  Future<PagedResponse<NotificationBroadcastModel>> getBroadcasts({
    String? search,
    String? category,
    String? status,
    int page = 0,
    int size = 10,
  });

  Future<NotificationBroadcastModel> getBroadcastById(int id);

  Future<NotificationBroadcastModel> createBroadcast(Map<String, dynamic> data);

  Future<NotificationBroadcastModel> updateBroadcast(
    int id,
    Map<String, dynamic> data,
  );

  Future<NotificationBroadcastModel> sendBroadcastNow(int id);

  Future<void> deleteBroadcast(int id);

  Future<String> uploadNotificationImage(Uint8List bytes, String fileName);

  Future<BroadcastDeliverySummaryModel> getBroadcastDeliveryLogs(
    int broadcastId, {
    String? search,
    String? channel,
    String? status,
  });

  Future<BroadcastDeliverySummaryModel> retryDeliveryLog(int logId);

  Future<BroadcastDeliverySummaryModel> retryFailedLogsForBroadcast(
    int broadcastId,
  );

  Future<List<NotificationTriggerModel>> getTriggers({
    String? search,
    String? category,
    String? eventGroup,
    String? targetAudience,
    bool? activeOnly,
  });

  Future<NotificationTriggerModel> getTriggerById(int id);

  Future<NotificationTriggerModel> toggleTrigger(int id, bool active);

  Future<NotificationTriggerModel> createTrigger(Map<String, dynamic> data);

  Future<NotificationTriggerModel> updateTrigger(
    int id,
    Map<String, dynamic> data,
  );

  Future<List<NotificationTriggerModel>> saveTriggerRulesBatch(
    List<Map<String, dynamic>> rules,
  );
}

class NotificationRepositoryImpl implements NotificationRepository {
  final ApiClient _apiClient;

  NotificationRepositoryImpl(this._apiClient);

  @override
  Future<NotificationOverviewModel> getOverview() async {
    final res = await _apiClient.get<NotificationOverviewModel>(
      ApiEndpoints.notificationsOverview,
      fromJson: (raw) =>
          NotificationOverviewModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<List<AdminAlertModel>> getAdminAlerts({
    String? search,
    String? category,
    String? status,
  }) async {
    final params = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (category != null && category.trim().isNotEmpty) {
      params['category'] = category.trim();
    }
    if (status != null && status.trim().isNotEmpty) {
      params['status'] = status.trim();
    }

    final res = await _apiClient.get<List<AdminAlertModel>>(
      ApiEndpoints.notificationAlerts,
      queryParameters: params,
      fromJson: (raw) {
        final list = raw as List<dynamic>;
        return list
            .map((e) => AdminAlertModel.fromJson(e as Map<String, dynamic>))
            .toList();
      },
    );
    return res.data ?? const [];
  }

  @override
  Future<void> markAlertRead(String alertKey) async {
    await _apiClient.post<void>(ApiEndpoints.notificationAlertRead(alertKey));
  }

  @override
  Future<void> markAllAlertsRead() async {
    await _apiClient.post<void>(ApiEndpoints.notificationAlertsReadAll);
  }

  @override
  Future<PagedResponse<NotificationBroadcastModel>> getBroadcasts({
    String? search,
    String? category,
    String? status,
    int page = 0,
    int size = 10,
  }) async {
    final params = <String, dynamic>{'page': page, 'size': size};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (category != null && category.trim().isNotEmpty) {
      params['category'] = category.trim();
    }
    if (status != null && status.trim().isNotEmpty) {
      params['status'] = status.trim();
    }

    final res = await _apiClient.getPaged<NotificationBroadcastModel>(
      ApiEndpoints.notificationBroadcasts,
      queryParameters: params,
      fromJsonItem: (raw) =>
          NotificationBroadcastModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<NotificationBroadcastModel> getBroadcastById(int id) async {
    final res = await _apiClient.get<NotificationBroadcastModel>(
      ApiEndpoints.notificationBroadcast(id),
      fromJson: (raw) =>
          NotificationBroadcastModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<NotificationBroadcastModel> createBroadcast(
    Map<String, dynamic> data,
  ) async {
    final res = await _apiClient.post<NotificationBroadcastModel>(
      ApiEndpoints.notificationBroadcasts,
      data: data,
      fromJson: (raw) =>
          NotificationBroadcastModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<NotificationBroadcastModel> updateBroadcast(
    int id,
    Map<String, dynamic> data,
  ) async {
    final res = await _apiClient.put<NotificationBroadcastModel>(
      ApiEndpoints.notificationBroadcast(id),
      data: data,
      fromJson: (raw) =>
          NotificationBroadcastModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<NotificationBroadcastModel> sendBroadcastNow(int id) async {
    final res = await _apiClient.post<NotificationBroadcastModel>(
      ApiEndpoints.notificationBroadcastSend(id),
      fromJson: (raw) =>
          NotificationBroadcastModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<void> deleteBroadcast(int id) async {
    await _apiClient.delete<void>(ApiEndpoints.notificationBroadcast(id));
  }

  @override
  Future<String> uploadNotificationImage(
    Uint8List bytes,
    String fileName,
  ) async {
    final response = await _apiClient.uploadFile(
      path: ApiEndpoints.fileUpload,
      fileBytes: bytes,
      fileName: fileName,
      additionalFields: {'folder': 'notifications'},
    );
    return response.data ?? '';
  }

  @override
  Future<BroadcastDeliverySummaryModel> getBroadcastDeliveryLogs(
    int broadcastId, {
    String? search,
    String? channel,
    String? status,
  }) async {
    final params = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (channel != null && channel.trim().isNotEmpty) {
      params['channel'] = channel.trim();
    }
    if (status != null && status.trim().isNotEmpty) {
      params['status'] = status.trim();
    }

    final res = await _apiClient.get<BroadcastDeliverySummaryModel>(
      ApiEndpoints.notificationBroadcastLogs(broadcastId),
      queryParameters: params,
      fromJson: (raw) =>
          BroadcastDeliverySummaryModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<BroadcastDeliverySummaryModel> retryDeliveryLog(int logId) async {
    final res = await _apiClient.post<BroadcastDeliverySummaryModel>(
      ApiEndpoints.notificationLogRetry(logId),
      fromJson: (raw) =>
          BroadcastDeliverySummaryModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<BroadcastDeliverySummaryModel> retryFailedLogsForBroadcast(
    int broadcastId,
  ) async {
    final res = await _apiClient.post<BroadcastDeliverySummaryModel>(
      ApiEndpoints.notificationBroadcastRetryFailed(broadcastId),
      fromJson: (raw) =>
          BroadcastDeliverySummaryModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<List<NotificationTriggerModel>> getTriggers({
    String? search,
    String? category,
    String? eventGroup,
    String? targetAudience,
    bool? activeOnly,
  }) async {
    final params = <String, dynamic>{};
    if (search != null && search.trim().isNotEmpty) {
      params['search'] = search.trim();
    }
    if (category != null && category.trim().isNotEmpty) {
      params['category'] = category.trim();
    }
    if (eventGroup != null && eventGroup.trim().isNotEmpty) {
      params['eventGroup'] = eventGroup.trim();
    }
    if (targetAudience != null && targetAudience.trim().isNotEmpty) {
      params['targetAudience'] = targetAudience.trim();
    }
    if (activeOnly != null) {
      params['activeOnly'] = activeOnly;
    }

    final res = await _apiClient.get<List<NotificationTriggerModel>>(
      ApiEndpoints.notificationTriggers,
      queryParameters: params,
      fromJson: (raw) {
        final list = raw as List<dynamic>;
        return list
            .map(
              (e) =>
                  NotificationTriggerModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      },
    );
    return res.data ?? const [];
  }

  @override
  Future<NotificationTriggerModel> getTriggerById(int id) async {
    try {
      final res = await _apiClient.get<NotificationTriggerModel>(
        ApiEndpoints.notificationTrigger(id),
        fromJson: (raw) =>
            NotificationTriggerModel.fromJson(raw as Map<String, dynamic>),
      );
      if (res.data != null) {
        return res.data!;
      }
    } catch (_) {
      // Fallback to listing all triggers if single-trigger GET is unavailable.
    }
    final all = await getTriggers();
    return all.firstWhere(
      (t) => t.id == id,
      orElse: () => throw Exception('Notification trigger #$id not found.'),
    );
  }

  @override
  Future<NotificationTriggerModel> toggleTrigger(int id, bool active) async {
    final res = await _apiClient.patch<NotificationTriggerModel>(
      ApiEndpoints.notificationTriggerStatus(id),
      queryParameters: {'active': active},
      fromJson: (raw) =>
          NotificationTriggerModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<NotificationTriggerModel> createTrigger(
    Map<String, dynamic> data,
  ) async {
    final res = await _apiClient.post<NotificationTriggerModel>(
      ApiEndpoints.notificationTriggers,
      data: data,
      fromJson: (raw) =>
          NotificationTriggerModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<NotificationTriggerModel> updateTrigger(
    int id,
    Map<String, dynamic> data,
  ) async {
    final res = await _apiClient.put<NotificationTriggerModel>(
      ApiEndpoints.notificationTrigger(id),
      data: data,
      fromJson: (raw) =>
          NotificationTriggerModel.fromJson(raw as Map<String, dynamic>),
    );
    return res.data!;
  }

  @override
  Future<List<NotificationTriggerModel>> saveTriggerRulesBatch(
    List<Map<String, dynamic>> rules,
  ) async {
    final res = await _apiClient.put<List<NotificationTriggerModel>>(
      ApiEndpoints.notificationTriggersBatch,
      data: rules,
      fromJson: (raw) {
        final list = raw as List<dynamic>;
        return list
            .map(
              (e) =>
                  NotificationTriggerModel.fromJson(e as Map<String, dynamic>),
            )
            .toList();
      },
    );
    return res.data ?? const [];
  }
}
