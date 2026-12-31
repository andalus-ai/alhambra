import 'dart:async';

import 'package:commerce_pos_hardware_mobile_adapter/commerce_pos_hardware_mobile_adapter.dart';
import 'package:commerce_pos_mobile_host/commerce_pos_mobile_host.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('does not offer camera startup when mounted in background', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final driver = _FakeDriver();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );

    final startButton = tester.widget<FilledButton>(
      find.byType(FilledButton),
    );
    expect(startButton.onPressed, isNull);
    await tester.tap(find.text('Start scanning'));
    await tester.pump();
    expect(driver.startCalls, 0);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(driver.startCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('mounts preview before explicit user start and stops on pause', (
    tester,
  ) async {
    final driver = _FakeDriver();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );

    expect(driver.previewCalls, 1);
    expect(driver.startCalls, 0);
    expect(find.text('Start scanning'), findsOneWidget);

    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();

    expect(driver.startCalls, 1);
    expect(find.text('Stop scanning'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();

    expect(driver.stopCalls, 1);
    expect(find.text('Start scanning'), findsOneWidget);
    expect(find.text('Paused — tap Start to scan again'), findsOneWidget);

    // Returning to foreground must not restart the camera.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(driver.startCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets(
    'does not report scanning when app pauses during camera startup',
    (tester) async {
      final driver = _FakeDriver()..startGate = Completer<void>();
      final composition = POSMobileHardwareComposition(
        scanner: MobilePOSBarcodeScanner(driver: driver),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: POSMobileScannerHostView(composition: composition),
          ),
        ),
      );

      await tester.tap(find.text('Start scanning'));
      await tester.pump();
      expect(driver.startCalls, 1);
      expect(find.text('Starting…'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();

      driver.startGate!.complete();
      await tester.pumpAndSettle();

      expect(driver.stopCalls, 1);
      expect(find.text('Start scanning'), findsOneWidget);
      expect(find.text('Paused — tap Start to scan again'), findsOneWidget);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(driver.startCalls, 1);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(driver.disposeCalls, 1);
    },
  );

  testWidgets('keeps a pending start stopped after a pause and quick resume', (
    tester,
  ) async {
    final driver = _FakeDriver()..startGate = Completer<void>();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );

    await tester.tap(find.text('Start scanning'));
    await tester.pump();
    expect(driver.startCalls, 1);

    // The app returns to foreground before the native start future resolves.
    // The lifecycle transition must still invalidate that pending start.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    driver.startGate!.complete();
    await tester.pumpAndSettle();

    expect(driver.stopCalls, 1);
    expect(find.text('Start scanning'), findsOneWidget);
    expect(find.text('Paused — tap Start to scan again'), findsOneWidget);

    // Resume never auto-starts. A fresh user action is required.
    expect(driver.startCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('stops a failed scan session and allows explicit recovery', (
    tester,
  ) async {
    final driver = _FakeDriver();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );

    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(driver.startCalls, 1);
    expect(find.text('Stop scanning'), findsOneWidget);

    driver.controller.addError(
      const MobilePOSBarcodeScannerException(
        MobilePOSBarcodeScannerFailure.unknown,
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(driver.stopCalls, 1);
    expect(
      find.text(
        'Unable to start the camera. Check camera access and try again.',
      ),
      findsOneWidget,
    );
    expect(find.text('Start scanning'), findsOneWidget);

    // The adapter's running state was cleared by stop(), so a new
    // explicit user action reaches the native driver again.
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(driver.startCalls, 2);
    expect(find.text('Stop scanning'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('locks scanner after stream error when camera stop fails', (
    tester,
  ) async {
    final driver = _FakeDriver();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(driver.startCalls, 1);

    driver.stopError = StateError('native stop failed');
    driver.controller.addError(
      const MobilePOSBarcodeScannerException(
        MobilePOSBarcodeScannerFailure.unknown,
      ),
    );
    await tester.pump();
    await tester.pumpAndSettle();

    expect(driver.stopCalls, 1);
    expect(
      find.text('Unable to stop the camera. Close and reopen the scanner.'),
      findsOneWidget,
    );
    expect(find.text('Close and reopen scanner'), findsOneWidget);

    // A failed native stop leaves adapter ownership uncertain. Do not let
    // another Start falsely report success from the adapter's cached state.
    await tester.tap(find.text('Close and reopen scanner'));
    await tester.pumpAndSettle();
    expect(driver.startCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('publishes paused state while camera stop is pending', (
    tester,
  ) async {
    final driver = _FakeDriver()..stopGate = Completer<void>();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(find.text('Stop scanning'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();

    // The host exposes an explicit stopping state and prevents a new start
    // until native shutdown has completed.
    expect(find.text('Stopping…'), findsOneWidget);
    expect(find.text('Start scanning'), findsNothing);
    expect(find.text('Pausing camera…'), findsOneWidget);
    expect(driver.stopCalls, 1);

    // Further background notifications must not enqueue duplicate stops.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await tester.pump();
    expect(driver.stopCalls, 1);

    driver.stopGate!.complete();
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('locks scanner when lifecycle stop fails', (tester) async {
    final driver = _FakeDriver();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(driver.startCalls, 1);

    driver.stopError = StateError('native stop failed');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();

    expect(driver.stopCalls, 1);
    expect(
      find.text('Unable to stop the camera. Close and reopen the scanner.'),
      findsOneWidget,
    );
    expect(find.text('Close and reopen scanner'), findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Close and reopen scanner'));
    await tester.pumpAndSettle();
    expect(driver.startCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('maps permission denial to actionable host guidance', (
    tester,
  ) async {
    final driver = _FakeDriver()
      ..startError = const MobilePOSBarcodeScannerException(
        MobilePOSBarcodeScannerFailure.permissionDenied,
      );
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Camera permission denied'), findsOneWidget);
    expect(driver.startCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets(
    'does not let an old pending start affect a replacement composition',
    (tester) async {
      final oldDriver = _FakeDriver()..startGate = Completer<void>();
      final oldComposition = POSMobileHardwareComposition(
        scanner: MobilePOSBarcodeScanner(driver: oldDriver),
      );
      final newDriver = _FakeDriver();
      final newComposition = POSMobileHardwareComposition(
        scanner: MobilePOSBarcodeScanner(driver: newDriver),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: POSMobileScannerHostView(composition: oldComposition),
          ),
        ),
      );
      await tester.tap(find.text('Start scanning'));
      await tester.pump();
      expect(oldDriver.startCalls, 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: POSMobileScannerHostView(composition: newComposition),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Camera is idle'), findsOneWidget);
      expect(newDriver.startCalls, 0);

      oldDriver.startGate!.complete();
      await tester.pumpAndSettle();

      expect(oldDriver.stopCalls, 1);
      expect(oldDriver.disposeCalls, 1);
      expect(newDriver.startCalls, 0);
      expect(find.text('Start scanning'), findsOneWidget);
      expect(find.text('Scanning'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(newDriver.disposeCalls, 1);
    },
  );

  testWidgets(
    'serializes rapid composition replacements before camera startup',
    (tester) async {
      final oldDriver = _FakeDriver()..stopGate = Completer<void>();
      final oldComposition = POSMobileHardwareComposition(
        scanner: MobilePOSBarcodeScanner(driver: oldDriver),
      );
      final middleDriver = _FakeDriver();
      final middleComposition = POSMobileHardwareComposition(
        scanner: MobilePOSBarcodeScanner(driver: middleDriver),
      );
      final currentDriver = _FakeDriver();
      final currentComposition = POSMobileHardwareComposition(
        scanner: MobilePOSBarcodeScanner(driver: currentDriver),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: POSMobileScannerHostView(composition: oldComposition),
          ),
        ),
      );
      await tester.tap(find.text('Start scanning'));
      await tester.pumpAndSettle();
      expect(oldDriver.startCalls, 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: POSMobileScannerHostView(composition: middleComposition),
          ),
        ),
      );
      await tester.pump();
      expect(oldDriver.stopCalls, 1);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: POSMobileScannerHostView(composition: currentComposition),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.text('Start scanning'));
      await tester.pump();

      expect(currentDriver.startCalls, 0);
      expect(middleDriver.disposeCalls, 0);
      expect(find.text('Starting…'), findsOneWidget);

      oldDriver.stopGate!.complete();
      await tester.pumpAndSettle();

      expect(oldDriver.disposeCalls, 1);
      expect(middleDriver.disposeCalls, 1);
      expect(currentDriver.startCalls, 1);
      expect(find.text('Stop scanning'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(currentDriver.disposeCalls, 1);
    },
  );

  testWidgets('fails closed when a replaced composition cannot be disposed', (
    tester,
  ) async {
    final oldDriver = _FakeDriver();
    final oldComposition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: oldDriver),
    );
    final replacementDriver = _FakeDriver();
    final replacementComposition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: replacementDriver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: oldComposition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(oldDriver.startCalls, 1);

    oldDriver.stopError = StateError('native stop failed');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: replacementComposition),
        ),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();

    expect(oldDriver.stopCalls, 1);
    expect(replacementDriver.startCalls, 0);
    expect(
      find.text(
        'Unable to release the previous camera. Close and reopen the scanner.',
      ),
      findsOneWidget,
    );
    expect(find.text('Close and reopen scanner'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(replacementDriver.disposeCalls, 1);
  });

  testWidgets('coalesces user and lifecycle stop requests', (tester) async {
    final driver = _FakeDriver()..stopGate = Completer<void>();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(find.text('Stop scanning'), findsOneWidget);

    await tester.tap(find.text('Stop scanning'));
    await tester.pump();
    expect(driver.stopCalls, 1);

    // A lifecycle stop arrives while the explicit user stop is still pending.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(driver.stopCalls, 1);

    driver.stopGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Start scanning'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('coalesces stream-error cleanup with lifecycle shutdown', (
    tester,
  ) async {
    final driver = _FakeDriver()..stopGate = Completer<void>();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(driver.stopCalls, 1);

    driver.controller.addError(
      const MobilePOSBarcodeScannerException(
        MobilePOSBarcodeScannerFailure.unknown,
      ),
    );
    await tester.pump();
    expect(driver.stopCalls, 1);

    driver.stopGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Start scanning'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('does not allow a new start while user stop is pending', (
    tester,
  ) async {
    final driver = _FakeDriver()..stopGate = Completer<void>();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Stop scanning'));
    await tester.pump();

    expect(find.text('Stopping…'), findsOneWidget);
    expect(find.text('Start scanning'), findsNothing);
    expect(driver.startCalls, 1);

    driver.stopGate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Start scanning'), findsOneWidget);
    expect(driver.startCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    expect(driver.disposeCalls, 1);
  });

  testWidgets('disposes a composition safely during pending startup', (
    tester,
  ) async {
    final driver = _FakeDriver()..startGate = Completer<void>();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: POSMobileScannerHostView(composition: composition),
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'));
    await tester.pump();
    expect(driver.startCalls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    driver.startGate!.complete();
    await tester.pumpAndSettle();

    // The adapter's disposal queue owns native shutdown even though the host
    // has already been removed and its pending start continuation is stale.
    expect(driver.stopCalls, 1);
    expect(driver.disposeCalls, 1);
  });

  testWidgets(
    'stream error wins over lifecycle pause after shared stop succeeds',
    (tester) async {
      final driver = _FakeDriver()..stopGate = Completer<void>();
      final composition = POSMobileHardwareComposition(
        scanner: MobilePOSBarcodeScanner(driver: driver),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: POSMobileScannerHostView(composition: composition),
          ),
        ),
      );
      await tester.tap(find.text('Start scanning'));
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      driver.controller.addError(
        const MobilePOSBarcodeScannerException(
          MobilePOSBarcodeScannerFailure.unknown,
        ),
      );
      await tester.pump();
      expect(driver.stopCalls, 1);

      driver.stopGate!.complete();
      await tester.pumpAndSettle();

      expect(driver.stopCalls, 1);
      expect(
        find.text('Unable to start the camera. Check camera access and try again.'),
        findsOneWidget,
      );
      expect(find.text('Paused — tap Start to scan again'), findsNothing);
      expect(find.text('Start scanning'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(driver.disposeCalls, 1);
    },
  );

  testWidgets(
    'retains reopen-required when lifecycle and stream error share a failed stop',
    (tester) async {
      final driver = _FakeDriver()
        ..stopGate = Completer<void>()
        ..stopError = StateError('native stop failed');
      final composition = POSMobileHardwareComposition(
        scanner: MobilePOSBarcodeScanner(driver: driver),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: POSMobileScannerHostView(composition: composition),
          ),
        ),
      );
      await tester.tap(find.text('Start scanning'));
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      driver.controller.addError(
        const MobilePOSBarcodeScannerException(
          MobilePOSBarcodeScannerFailure.unknown,
        ),
      );
      await tester.pump();
      expect(driver.stopCalls, 1);

      driver.stopGate!.complete();
      await tester.pumpAndSettle();

      expect(driver.stopCalls, 1);
      expect(
        find.text('Unable to stop the camera. Close and reopen the scanner.'),
        findsOneWidget,
      );
      expect(find.text('Close and reopen scanner'), findsOneWidget);
      expect(find.text('Start scanning'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(driver.disposeCalls, 1);
    },
  );

  test('injects only the selected optional barcode capability', () {
    final driver = _FakeDriver();
    final composition = POSMobileHardwareComposition(
      scanner: MobilePOSBarcodeScanner(driver: driver),
    );

    expect(composition.adapters.barcodeScanner, same(composition.scanner));
    expect(composition.adapters.receiptPrinter, isNull);
    expect(composition.adapters.cashDrawer, isNull);
  });
}

class _FakeDriver implements MobilePOSScannerDriver {
  final StreamController<MobilePOSScannerReading> controller =
      StreamController<MobilePOSScannerReading>.broadcast();

  int previewCalls = 0;
  int startCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;
  Object? startError;
  Object? stopError;
  Completer<void>? startGate;
  Completer<void>? stopGate;

  @override
  Stream<MobilePOSScannerReading> get readings => controller.stream;

  @override
  Widget buildPreview() {
    previewCalls++;
    return const ColoredBox(color: Colors.black);
  }

  @override
  Future<void> start() async {
    startCalls++;
    await startGate?.future;
    if (startError case final error?) throw error;
  }

  @override
  Future<void> stop() async {
    stopCalls++;
    await stopGate?.future;
    if (stopError case final error?) throw error;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    await controller.close();
  }
}
