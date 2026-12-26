// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:async';
// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;

/// Web browser connectivity probe combining `navigator.onLine` events with a
/// lightweight `no-cors` internet reachability check so `localhost` / virtual
/// adapters do not report false-positive online status when Wi-Fi is disabled.
class ConnectivityProbe {
  ConnectivityProbe._();

  static const List<String> _internetProbeUrls = [
    'https://www.gstatic.com/generate_204',
    'https://1.1.1.1/cdn-cgi/trace',
  ];

  static bool get isBrowserOnline => html.window.navigator.onLine ?? true;

  static Stream<bool> get onOnlineChanged {
    late StreamController<bool> controller;
    StreamSubscription<html.Event>? onlineSub;
    StreamSubscription<html.Event>? offlineSub;

    controller = StreamController<bool>.broadcast(
      onListen: () {
        onlineSub = html.window.onOnline.listen((_) {
          if (!controller.isClosed) controller.add(true);
        });
        offlineSub = html.window.onOffline.listen((_) {
          if (!controller.isClosed) controller.add(false);
        });
      },
      onCancel: () async {
        await onlineSub?.cancel();
        await offlineSub?.cancel();
      },
    );

    return controller.stream;
  }

  static Future<bool> hasInternetAccess() async {
    if (!(html.window.navigator.onLine ?? true)) {
      return false;
    }

    for (final url in _internetProbeUrls) {
      try {
        await html.window.fetch(url, {
          'method': 'GET',
          'mode': 'no-cors',
          'cache': 'no-store',
        }).timeout(const Duration(seconds: 3));
        return true;
      } catch (_) {
        // Try next internet reachability endpoint.
      }
    }
    return false;
  }
}
