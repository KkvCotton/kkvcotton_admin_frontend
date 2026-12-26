import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kkvcotton_admin_frontend/common/components/service_status_banner.dart';
import 'package:kkvcotton_admin_frontend/core/network/service_status_provider.dart';

class _TestServiceStatusNotifier extends ServiceStatusNotifier {
  _TestServiceStatusNotifier(ServiceStatusState initial)
      : super(startMonitoring: false) {
    state = initial;
  }

  void setTestState(ServiceStatusState next) {
    state = next;
  }
}

void main() {
  Widget buildTestApp(_TestServiceStatusNotifier notifier) {
    return ProviderScope(
      overrides: [
        serviceStatusProvider.overrideWith((_) => notifier),
      ],
      child: const MaterialApp(
        home: ServiceStatusBannerOverlay(
          child: Scaffold(
            body: Center(child: Text('Storefront Body')),
          ),
        ),
      ),
    );
  }

  testWidgets('displays no internet, back online, server unavailable, and server available notices', (tester) async {
    final notifier = _TestServiceStatusNotifier(const ServiceStatusState());

    await tester.pumpWidget(buildTestApp(notifier));
    expect(find.text('Storefront Body'), findsOneWidget);
    expect(find.text('No internet connection available'), findsNothing);

    notifier.setTestState(
      const ServiceStatusState(
        internetStatus: InternetStatus.offline,
        activeNotice: StatusToastType.noInternet,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('No internet connection available'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    notifier.setTestState(
      const ServiceStatusState(
        internetStatus: InternetStatus.online,
        activeNotice: StatusToastType.backOnline,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Back online'), findsOneWidget);

    notifier.setTestState(
      const ServiceStatusState(
        internetStatus: InternetStatus.online,
        serverStatus: ServerStatus.unavailable,
        activeNotice: StatusToastType.serverUnavailable,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Server is currently unavailable'), findsOneWidget);

    notifier.setTestState(
      const ServiceStatusState(
        internetStatus: InternetStatus.online,
        serverStatus: ServerStatus.available,
        activeNotice: StatusToastType.serverAvailable,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Server is available now'), findsOneWidget);

    notifier.dismissNotice();
    await tester.pumpAndSettle();
    expect(find.text('Server is available now'), findsNothing);
  });
}
