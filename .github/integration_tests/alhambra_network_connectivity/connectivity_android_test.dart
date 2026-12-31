import 'dart:async';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_network_connectivity/alhambra_network_connectivity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'reports Android airplane-mode offline and online transitions',
    (_) async {
      final monitor = ConnectivityPlusMonitor();
      final offline = Completer<void>();
      final online = Completer<void>();
      final subscription = monitor.status.listen((status) {
        if (status == ConnectivityStatus.offline && !offline.isCompleted) {
          offline.complete();
        }
        if (status == ConnectivityStatus.online && !online.isCompleted) {
          online.complete();
        }
      });

      try {
        // Wait for the initial platform snapshot before asking the runner to
        // toggle airplane mode. The runner waits for the readiness marker.
        for (var attempt = 0;
            attempt < 60 &&
                monitor.currentStatus == ConnectivityStatus.unknown;
            attempt++) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
        }

        expect(
          monitor.currentStatus,
          ConnectivityStatus.online,
          reason: 'The emulator must begin with an active network interface.',
        );
        // The workflow observes this marker before issuing the adb transition.
        // ignore: avoid_print
        print('CONNECTIVITY_TRANSITION_TEST_READY');

        await offline.future.timeout(const Duration(seconds: 45));
        await online.future.timeout(const Duration(seconds: 45));
        expect(monitor.currentStatus, ConnectivityStatus.online);
      } finally {
        await subscription.cancel();
        await monitor.dispose();
      }
    },
  );
}
