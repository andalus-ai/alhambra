import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_network_connectivity/alhambra_network_connectivity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'registers the native connectivity plugin and disposes cleanly',
    (_) async {
      final monitor = ConnectivityPlusMonitor();
      final completed = <ConnectivityStatus>[];
      final subscription = monitor.status.listen(completed.add);

      // The initial platform query is asynchronous. A bounded wait avoids
      // turning an unavailable plugin into an unbounded CI hang.
      for (var attempt = 0;
          attempt < 30 &&
              monitor.currentStatus == ConnectivityStatus.unknown;
          attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }

      expect(
        monitor.currentStatus,
        isNot(ConnectivityStatus.unknown),
        reason: 'The real Android connectivity plugin should return an initial snapshot.',
      );
      expect(monitor, isA<ConnectivityMonitor>());

      await monitor.dispose();
      await subscription.cancel();
    },
  );
}
