import 'dart:async';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_network_connectivity/alhambra_network_connectivity.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart' hide test;
import 'package:flutter_test/flutter_test.dart' as flutter_test;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ConnectivityPlusMonitor source contract', () {
    late StreamController<List<ConnectivityResult>> changes;

    setUp(() {
      changes = StreamController<List<ConnectivityResult>>.broadcast();
    });

    tearDown(() async {
      await changes.close();
    });

    flutter_test.test('maps an empty initial snapshot to offline', () async {
      final monitor = ConnectivityPlusMonitor.withSource(
        checkConnectivity: () async => <ConnectivityResult>[],
        connectivityChanges: changes.stream,
      );
      await Future<void>.delayed(Duration.zero);
      expect(monitor.currentStatus, ConnectivityStatus.offline);
      await monitor.dispose();
    });

    flutter_test.test('maps none to offline and any active interface to online', () async {
      final monitor = ConnectivityPlusMonitor.withSource(
        checkConnectivity: () async => <ConnectivityResult>[
          ConnectivityResult.wifi,
        ],
        connectivityChanges: changes.stream,
      );
      final events = <ConnectivityStatus>[];
      final subscription = monitor.status.listen(events.add);

      await Future<void>.delayed(Duration.zero);
      expect(monitor.currentStatus, ConnectivityStatus.online);

      changes.add(<ConnectivityResult>[ConnectivityResult.none]);
      changes.add(<ConnectivityResult>[
        ConnectivityResult.none,
        ConnectivityResult.wifi,
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(events, <ConnectivityStatus>[
        ConnectivityStatus.offline,
        ConnectivityStatus.online,
      ]);
      expect(monitor.currentStatus, ConnectivityStatus.online);

      await subscription.cancel();
      await monitor.dispose();
    });

    flutter_test.test('suppresses duplicate mapped states', () async {
      final monitor = ConnectivityPlusMonitor.withSource(
        checkConnectivity: () async => <ConnectivityResult>[],
        connectivityChanges: changes.stream,
      );
      final events = <ConnectivityStatus>[];
      final subscription = monitor.status.listen(events.add);

      await Future<void>.delayed(Duration.zero);
      changes.add(<ConnectivityResult>[ConnectivityResult.wifi]);
      changes.add(<ConnectivityResult>[ConnectivityResult.mobile]);
      changes.add(<ConnectivityResult>[ConnectivityResult.mobile]);
      await Future<void>.delayed(Duration.zero);

      expect(events, <ConnectivityStatus>[ConnectivityStatus.online]);
      await subscription.cancel();
      await monitor.dispose();
    });

    flutter_test.test('does not let a late initial snapshot overwrite a newer event') async {
      final initial = Completer<List<ConnectivityResult>>();
      final monitor = ConnectivityPlusMonitor.withSource(
        checkConnectivity: () => initial.future,
        connectivityChanges: changes.stream,
      );

      changes.add(<ConnectivityResult>[ConnectivityResult.none]);
      await Future<void>.delayed(Duration.zero);
      initial.complete(<ConnectivityResult>[ConnectivityResult.wifi]);
      await Future<void>.delayed(Duration.zero);

      expect(monitor.currentStatus, ConnectivityStatus.offline);
      await monitor.dispose();
    });

    flutter_test.test('dispose cancels the source subscription and is idempotent') async {
      var sourceCancelled = false;
      final source = StreamController<List<ConnectivityResult>>.broadcast(
        onCancel: () => sourceCancelled = true,
      );
      final monitor = ConnectivityPlusMonitor.withSource(
        checkConnectivity: () async => <ConnectivityResult>[
          ConnectivityResult.wifi,
        ],
        connectivityChanges: source.stream,
      );

      await monitor.dispose();
      await monitor.dispose();

      expect(sourceCancelled, isTrue);
      await source.close();
    });

    flutter_test.test('implements the shared ConnectivityMonitor contract', () async {
      final monitor = ConnectivityPlusMonitor.withSource(
        checkConnectivity: () async => <ConnectivityResult>[],
        connectivityChanges: changes.stream,
      );

      expect(monitor, isA<ConnectivityMonitor>());
      expect(monitor.status.isBroadcast, isTrue);
      await monitor.dispose();
    });
  });

  group('SimpleConnectivityMonitor test double', () {
    late SimpleConnectivityMonitor monitor;

    setUp(() => monitor = SimpleConnectivityMonitor());
    tearDown(() => monitor.dispose());

    flutter_test.test('starts online by default', () {
      expect(monitor.currentStatus, ConnectivityStatus.online);
    });

    flutter_test.test('can be initialized offline', () {
      final offline = SimpleConnectivityMonitor(
        initialStatus: ConnectivityStatus.offline,
      );
      expect(offline.currentStatus, ConnectivityStatus.offline);
      offline.dispose();
    });

    flutter_test.test('setStatus updates currentStatus and emits changes', () async {
      final events = <ConnectivityStatus>[];
      final subscription = monitor.status.listen(events.add);

      monitor.setStatus(ConnectivityStatus.offline);
      monitor.setStatus(ConnectivityStatus.online);
      await Future<void>.delayed(Duration.zero);

      expect(monitor.currentStatus, ConnectivityStatus.online);
      expect(events, <ConnectivityStatus>[
        ConnectivityStatus.offline,
        ConnectivityStatus.online,
      ]);
      await subscription.cancel();
    });
  });
}
