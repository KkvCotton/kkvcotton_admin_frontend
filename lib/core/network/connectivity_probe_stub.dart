import 'dart:io';

/// Native (Android/iOS/Desktop) network connectivity probe.
class ConnectivityProbe {
  ConnectivityProbe._();

  static bool get isBrowserOnline => true;

  static Stream<bool> get onOnlineChanged => const Stream<bool>.empty();

  static Future<bool> hasInternetAccess() async {
    for (final host in const ['dns.google', 'one.one.one.one']) {
      try {
        final result = await InternetAddress.lookup(host).timeout(
          const Duration(seconds: 3),
        );
        if (result.isNotEmpty && result.first.rawAddress.isNotEmpty) {
          return true;
        }
      } catch (_) {
        // Try next DNS fallback host.
      }
    }
    return false;
  }
}
