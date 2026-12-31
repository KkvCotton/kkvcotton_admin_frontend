import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/models/notification_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/repositories/notification_repository.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  return NotificationRepositoryImpl(apiClient);
});

enum NotificationTab { alerts, broadcasts, triggers }

class NotificationFilterState {
  final NotificationTab activeTab;
  final String search;
  final String? category;
  final String? status;
  final int page;
  final int size;

  const NotificationFilterState({
    this.activeTab = NotificationTab.alerts,
    this.search = '',
    this.category,
    this.status,
    this.page = 0,
    this.size = 10,
  });

  NotificationFilterState copyWith({
    NotificationTab? activeTab,
    String? search,
    String? category,
    bool clearCategory = false,
    String? status,
    bool clearStatus = false,
    int? page,
    int? size,
  }) {
    return NotificationFilterState(
      activeTab: activeTab ?? this.activeTab,
      search: search ?? this.search,
      category: clearCategory ? null : (category ?? this.category),
      status: clearStatus ? null : (status ?? this.status),
      page: page ?? this.page,
      size: size ?? this.size,
    );
  }
}

final notificationFilterProvider =
    StateProvider<NotificationFilterState>((ref) {
  return const NotificationFilterState();
});

final notificationOverviewProvider =
    FutureProvider.autoDispose<NotificationOverviewModel>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  return repo.getOverview();
});

final adminAlertsProvider =
    FutureProvider.autoDispose<List<AdminAlertModel>>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  final filter = ref.watch(notificationFilterProvider);
  return repo.getAdminAlerts(
    search: filter.search,
    category: filter.category,
    status: filter.status,
  );
});

final broadcastsListProvider =
    FutureProvider.autoDispose<PagedResponse<NotificationBroadcastModel>>(
        (ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  final filter = ref.watch(notificationFilterProvider);
  return repo.getBroadcasts(
    search: filter.search,
    category: filter.category,
    status: filter.status,
    page: filter.page,
    size: filter.size,
  );
});

final triggersListProvider =
    FutureProvider.autoDispose<List<NotificationTriggerModel>>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  final filter = ref.watch(notificationFilterProvider);
  bool? activeOnly;
  if (filter.status == 'ACTIVE') activeOnly = true;
  if (filter.status == 'PAUSED') activeOnly = false;
  return repo.getTriggers(
    search: filter.search,
    category: filter.category,
    activeOnly: activeOnly,
  );
});

class BroadcastLogsFilterState {
  final String search;
  final String? channel;
  final String? status;

  const BroadcastLogsFilterState({
    this.search = '',
    this.channel,
    this.status,
  });

  BroadcastLogsFilterState copyWith({
    String? search,
    String? channel,
    bool clearChannel = false,
    String? status,
    bool clearStatus = false,
  }) {
    return BroadcastLogsFilterState(
      search: search ?? this.search,
      channel: clearChannel ? null : (channel ?? this.channel),
      status: clearStatus ? null : (status ?? this.status),
    );
  }
}

final broadcastLogsFilterProvider = StateProvider.autoDispose
    .family<BroadcastLogsFilterState, int>((ref, broadcastId) {
  return const BroadcastLogsFilterState();
});

final broadcastDeliveryLogsProvider = FutureProvider.autoDispose
    .family<BroadcastDeliverySummaryModel, int>((ref, broadcastId) async {
  final repo = ref.watch(notificationRepositoryProvider);
  final filter = ref.watch(broadcastLogsFilterProvider(broadcastId));
  return repo.getBroadcastDeliveryLogs(
    broadcastId,
    search: filter.search,
    channel: filter.channel,
    status: filter.status,
  );
});

class TriggersDedicatedFilterState {
  final String search;
  final String? eventGroup;
  final String? targetAudience;

  const TriggersDedicatedFilterState({
    this.search = '',
    this.eventGroup,
    this.targetAudience,
  });

  TriggersDedicatedFilterState copyWith({
    String? search,
    String? eventGroup,
    bool clearEventGroup = false,
    String? targetAudience,
    bool clearTargetAudience = false,
  }) {
    return TriggersDedicatedFilterState(
      search: search ?? this.search,
      eventGroup: clearEventGroup ? null : (eventGroup ?? this.eventGroup),
      targetAudience:
          clearTargetAudience ? null : (targetAudience ?? this.targetAudience),
    );
  }
}

final triggersDedicatedFilterProvider =
    StateProvider.autoDispose<TriggersDedicatedFilterState>((ref) {
  return const TriggersDedicatedFilterState();
});

final dedicatedTriggersListProvider =
    FutureProvider.autoDispose<List<NotificationTriggerModel>>((ref) async {
  final repo = ref.watch(notificationRepositoryProvider);
  final filter = ref.watch(triggersDedicatedFilterProvider);
  return repo.getTriggers(
    search: filter.search,
    eventGroup: filter.eventGroup,
    targetAudience: filter.targetAudience,
  );
});
