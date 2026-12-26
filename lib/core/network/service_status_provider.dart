import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/network/connectivity_probe.dart';

enum InternetStatus { online, offline }

enum ServerStatus { unknown, available, unavailable }

enum StatusToastType {
  none,
  noInternet,
  backOnline,
  serverUnavailable,
  serverAvailable,
}

class ServiceStatusState {
  final InternetStatus internetStatus;
  final ServerStatus serverStatus;
  final StatusToastType activeNotice;
  final bool isChecking;
  final DateTime? lastCheckedAt;

  const ServiceStatusState({
    this.internetStatus = InternetStatus.online,
    this.serverStatus = ServerStatus.unknown,
    this.activeNotice = StatusToastType.none,
    this.isChecking = false,
    this.lastCheckedAt,
  });

  bool get isOffline => internetStatus == InternetStatus.offline;
  bool get isServerUnavailable =>
      internetStatus == InternetStatus.online &&
      serverStatus == ServerStatus.unavailable;

  ServiceStatusState copyWith({
    InternetStatus? internetStatus,
    ServerStatus? serverStatus,
    StatusToastType? activeNotice,
    bool? isChecking,
    DateTime? lastCheckedAt,
  }) {
    return ServiceStatusState(
      internetStatus: internetStatus ?? this.internetStatus,
      serverStatus: serverStatus ?? this.serverStatus,
      activeNotice: activeNotice ?? this.activeNotice,
      isChecking: isChecking ?? this.isChecking,
      lastCheckedAt: lastCheckedAt ?? this.lastCheckedAt,
    );
  }
}

final serviceStatusProvider =
    StateNotifierProvider<ServiceStatusNotifier, ServiceStatusState>((ref) {
  final notifier = ServiceStatusNotifier();
  ref.onDispose(notifier.dispose);
  return notifier;
});

/// Monitors internet connectivity and Spring Boot backend availability across Web & Mobile.
class ServiceStatusNotifier extends StateNotifier<ServiceStatusState> {
  static const Duration _healthyPollInterval = Duration(seconds: 15);
  static const Duration _degradedPollInterval = Duration(seconds: 8);
  static const Duration _recoveryToastDuration = Duration(seconds: 4);

  late final Dio _healthDio;
  final bool _monitoringEnabled;
  StreamSubscription<bool>? _browserSub;
  Timer? _pollTimer;
  Timer? _autoDismissTimer;
  Future<void>? _inFlightCheck;

  ServiceStatusNotifier({bool startMonitoring = true})
      : _monitoringEnabled = startMonitoring,
        super(
          ServiceStatusState(
            internetStatus: ConnectivityProbe.isBrowserOnline
                ? InternetStatus.online
                : InternetStatus.offline,
            activeNotice: ConnectivityProbe.isBrowserOnline
                ? StatusToastType.none
                : StatusToastType.noInternet,
          ),
        ) {
    final serverOrigin =
        AppConfig.apiBaseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');
    _healthDio = Dio(
      BaseOptions(
        baseUrl: serverOrigin,
        connectTimeout: const Duration(seconds: 6),
        receiveTimeout: const Duration(seconds: 6),
      ),
    );

    if (startMonitoring) {
      _browserSub =
          ConnectivityProbe.onOnlineChanged.listen(_handleBrowserOnlineEvent);
      unawaited(checkStatus());
    }
  }

  void _handleBrowserOnlineEvent(bool online) {
    if (!online) {
      _cancelAutoDismiss();
      state = state.copyWith(
        internetStatus: InternetStatus.offline,
        activeNotice: StatusToastType.noInternet,
      );
      _schedulePoll(_degradedPollInterval);
      return;
    }

    // Always verify real internet reachability before announcing "Back online"
    // so local adapters or localhost traffic do not trigger false positives.
    unawaited(checkStatus());
  }

  void _schedulePoll(Duration delay) {
    if (!_monitoringEnabled) return;
    _pollTimer?.cancel();
    _pollTimer = Timer(delay, () {
      if (mounted) {
        unawaited(checkStatus());
      }
    });
  }

  void _cancelAutoDismiss() {
    _autoDismissTimer?.cancel();
    _autoDismissTimer = null;
  }

  void _scheduleAutoDismiss({bool afterSuccessVerify = false}) {
    if (!_monitoringEnabled) return;
    _cancelAutoDismiss();
    _autoDismissTimer = Timer(_recoveryToastDuration, () {
      if (!mounted) return;
      if (state.activeNotice == StatusToastType.backOnline ||
          state.activeNotice == StatusToastType.serverAvailable) {
        state = state.copyWith(activeNotice: StatusToastType.none);
      }
      if (afterSuccessVerify) {
        unawaited(checkStatus());
      }
    });
  }

  /// Dismisses temporary recovery banners on user tap.
  void dismissNotice() {
    _cancelAutoDismiss();
    if (state.activeNotice == StatusToastType.backOnline ||
        state.activeNotice == StatusToastType.serverAvailable) {
      state = state.copyWith(activeNotice: StatusToastType.none);
    }
  }

  /// Called when any API client call receives a valid HTTP response from the server.
  void reportServerAvailable() {
    if (!mounted) return;

    // If internet was offline, never infer internet restoration from a server response
    // (e.g. localhost loopback still responds when Wi-Fi is disabled); run a full check instead.
    if (state.internetStatus == InternetStatus.offline) {
      state = state.copyWith(serverStatus: ServerStatus.available);
      unawaited(checkStatus());
      return;
    }

    final wasServerDown = state.serverStatus == ServerStatus.unavailable;
    if (!wasServerDown && state.serverStatus == ServerStatus.available) {
      return;
    }

    final StatusToastType nextNotice = wasServerDown
        ? StatusToastType.serverAvailable
        : (state.activeNotice == StatusToastType.serverUnavailable
              ? StatusToastType.none
              : state.activeNotice);

    state = state.copyWith(
      serverStatus: ServerStatus.available,
      activeNotice: nextNotice,
      lastCheckedAt: DateTime.now(),
    );

    if (nextNotice == StatusToastType.serverAvailable) {
      _scheduleAutoDismiss();
    }
    _schedulePoll(_healthyPollInterval);
  }

  /// Called when an API call fails due to network timeout/error or 502/503/504.
  void reportServerUnreachable() {
    if (!mounted) return;
    unawaited(checkStatus(triggeredByFailure: true));
  }

  /// Verifies internet access and server `/actuator/health`.
  Future<void> checkStatus({bool triggeredByFailure = false}) {
    if (_inFlightCheck != null) return _inFlightCheck!;
    _inFlightCheck = _runCheck(triggeredByFailure: triggeredByFailure).whenComplete(() {
      _inFlightCheck = null;
    });
    return _inFlightCheck!;
  }

  Future<void> _runCheck({required bool triggeredByFailure}) async {
    if (!mounted) return;
    state = state.copyWith(isChecking: true);

    final hasInternet = await ConnectivityProbe.hasInternetAccess();
    if (!mounted) return;

    if (!hasInternet) {
      _cancelAutoDismiss();
      state = state.copyWith(
        internetStatus: InternetStatus.offline,
        activeNotice: StatusToastType.noInternet,
        isChecking: false,
        lastCheckedAt: DateTime.now(),
      );
      _schedulePoll(_degradedPollInterval);
      return;
    }

    final cameBackOnline = state.internetStatus == InternetStatus.offline;
    if (cameBackOnline) {
      state = state.copyWith(
        internetStatus: InternetStatus.online,
        activeNotice: StatusToastType.backOnline,
      );
      _scheduleAutoDismiss();
    }

    final serverOk = await _probeServerHealth();
    if (!mounted) return;

    if (serverOk) {
      final wasUnavailable = state.serverStatus == ServerStatus.unavailable;
      StatusToastType nextNotice = state.activeNotice;
      if (cameBackOnline) {
        nextNotice = StatusToastType.backOnline;
      } else if (wasUnavailable) {
        nextNotice = StatusToastType.serverAvailable;
      } else if (nextNotice == StatusToastType.serverUnavailable ||
          nextNotice == StatusToastType.noInternet) {
        nextNotice = StatusToastType.none;
      }

      state = state.copyWith(
        internetStatus: InternetStatus.online,
        serverStatus: ServerStatus.available,
        activeNotice: nextNotice,
        isChecking: false,
        lastCheckedAt: DateTime.now(),
      );

      if (nextNotice == StatusToastType.backOnline ||
          nextNotice == StatusToastType.serverAvailable) {
        _scheduleAutoDismiss();
      }
      _schedulePoll(_healthyPollInterval);
      return;
    }

    // On Web, if navigator.onLine is stale when network dropped, or if backend is down:
    // Surface serverUnavailable unless we are actively showing the brief backOnline banner.
    final nextNotice = cameBackOnline
        ? StatusToastType.backOnline
        : StatusToastType.serverUnavailable;

    state = state.copyWith(
      internetStatus: InternetStatus.online,
      serverStatus: ServerStatus.unavailable,
      activeNotice: nextNotice,
      isChecking: false,
      lastCheckedAt: DateTime.now(),
    );

    if (cameBackOnline) {
      _scheduleAutoDismiss(afterSuccessVerify: true);
    }
    _schedulePoll(_degradedPollInterval);
  }

  static bool isConnectivityOrGatewayFailure(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.unknown) {
      return e.response == null;
    }
    final status = e.response?.statusCode;
    return status == 502 || status == 503 || status == 504;
  }

  Future<bool> _probeServerHealth() async {
    try {
      final response = await _healthDio.get<dynamic>(
        '/actuator/health',
        options: Options(
          validateStatus: (status) => status != null && status < 500,
        ),
      );
      return response.statusCode != null && response.statusCode! < 500;
    } on DioException catch (e) {
      if (kDebugMode) {
        debugPrint('[ServiceStatus] Health probe failed: ${e.type} ${e.message}');
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    _browserSub?.cancel();
    _pollTimer?.cancel();
    _autoDismissTimer?.cancel();
    _healthDio.close(force: true);
    super.dispose();
  }
}
