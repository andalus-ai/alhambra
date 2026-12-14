import 'dart:async';

import 'package:commerce_pos_hardware_mobile_adapter/commerce_pos_hardware_mobile_adapter.dart';
import 'package:commerce_pos_hardware_plugin/commerce_pos_hardware_plugin.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

void main() {
  group('MobilePOSBarcodeScanner', () {
    test(
      'maps readings without changing payload and uses injected clock',
      () async {
        final driver = _FakeDriver();
        final instant = DateTime.utc(2026, 12, 12, 10);
        final scanner = MobilePOSBarcodeScanner(
          driver: driver,
          clock: () => instant,
        );
        final received = expectLater(
          scanner.scans,
          emits(
            isA<POSBarcodeScan>()
                .having((scan) => scan.value, 'value', ' 012345 ')
                .having((scan) => scan.symbology, 'symbology', 'code128')
                .having((scan) => scan.scannedAt, 'scannedAt', instant),
          ),
        );

        driver.readingController.add(
          const MobilePOSScannerReading(
            value: ' 012345 ',
            symbology: 'code128',
          ),
        );

        await received;
        await scanner.dispose();
      },
    );

    test('start and stop are idempotent', () async {
      final driver = _FakeDriver();
      final scanner = MobilePOSBarcodeScanner(driver: driver);

      await scanner.start();
      await scanner.start();
      expect(driver.startCalls, 1);

      await scanner.stop();
      await scanner.stop();
      expect(driver.stopCalls, 1);

      await scanner.dispose();
      expect(driver.disposeCalls, 1);
    });

    test('serializes concurrent lifecycle calls', () async {
      final driver = _FakeDriver()..startGate = Completer<void>();
      final scanner = MobilePOSBarcodeScanner(driver: driver);

      final starting = scanner.start();
      final stopping = scanner.stop();
      expect(driver.startCalls, 0);

      driver.startGate!.complete();
      await Future.wait([starting, stopping]);

      expect(driver.startCalls, 1);
      expect(driver.stopCalls, 1);
      await scanner.dispose();
    });

    test('dispose stops a running camera and is idempotent', () async {
      final driver = _FakeDriver();
      final scanner = MobilePOSBarcodeScanner(driver: driver);

      await scanner.start();
      await Future.wait([scanner.dispose(), scanner.dispose()]);

      expect(driver.stopCalls, 1);
      expect(driver.disposeCalls, 1);
      await expectLater(scanner.start(), throwsStateError);
    });

    test('dispose waits for an in-flight start then stops before release',
        () async {
      final driver = _FakeDriver()..startGate = Completer<void>();
      final scanner = MobilePOSBarcodeScanner(driver: driver);

      final starting = scanner.start();
      await Future<void>.delayed(Duration.zero);
      expect(driver.startCalls, 1);

      final disposing = scanner.dispose();
      expect(driver.stopCalls, 0);
      expect(driver.disposeCalls, 0);

      driver.startGate!.complete();
      await Future.wait([starting, disposing]);

      expect(driver.startCalls, 1);
      expect(driver.stopCalls, 1);
      expect(driver.disposeCalls, 1);
    });

    test('dispose request prevents a not-yet-started operation', () async {
      final driver = _FakeDriver();
      final scanner = MobilePOSBarcodeScanner(driver: driver);

      final starting = scanner.start();
      final disposing = scanner.dispose();

      await expectLater(starting, throwsStateError);
      await disposing;

      expect(driver.startCalls, 0);
      expect(driver.stopCalls, 0);
      expect(driver.disposeCalls, 1);
    });

    test(
      'sanitizes stream errors instead of exposing native messages',
      () async {
        final driver = _FakeDriver();
        final scanner = MobilePOSBarcodeScanner(driver: driver);
        final received = Completer<Object>();
        final subscription = scanner.scans.listen(
          (_) {},
          onError: (Object error) => received.complete(error),
        );

        driver.readingController.addError(
          StateError('sensitive native detail'),
        );

        final error = await received.future;
        expect(error, isA<MobilePOSBarcodeScannerException>());
        expect(error.toString(), isNot(contains('sensitive native detail')));

        await subscription.cancel();
        await scanner.dispose();
      },
    );

    test('maps permission denial to a sanitized failure code', () {
      final failure = MobilePOSBarcodeScannerException.from(
        MobileScannerException(
          errorCode: MobileScannerErrorCode.permissionDenied,
        ),
      );

      expect(
        failure.code,
        MobilePOSBarcodeScannerFailure.permissionDenied,
      );
    });

    test('maps an unattached preview to a stable failure code', () {
      final failure = MobilePOSBarcodeScannerException.from(
        MobileScannerException(
          errorCode: MobileScannerErrorCode.controllerNotAttached,
        ),
      );

      expect(
        failure.code,
        MobilePOSBarcodeScannerFailure.previewNotMounted,
      );
    });

    test('preview is delegated to the driver without starting capture', () {
      final driver = _FakeDriver();
      final scanner = MobilePOSBarcodeScanner(driver: driver);

      expect(scanner.preview, isA<SizedBox>());
      expect(driver.startCalls, 0);
    });

    test('a failed start does not poison later cleanup', () async {
      final driver = _FakeDriver()..startError = StateError('camera failure');
      final scanner = MobilePOSBarcodeScanner(driver: driver);

      await expectLater(scanner.start(), throwsStateError);
      await scanner.dispose();
      expect(driver.disposeCalls, 1);
    });
  });
}

class _FakeDriver implements MobilePOSScannerDriver {
  final StreamController<MobilePOSScannerReading> readingController =
      StreamController<MobilePOSScannerReading>.broadcast();

  int startCalls = 0;
  int stopCalls = 0;
  int disposeCalls = 0;
  Completer<void>? startGate;
  Object? startError;

  @override
  Stream<MobilePOSScannerReading> get readings => readingController.stream;

  @override
  Future<void> start() async {
    startCalls++;
    await startGate?.future;
    if (startError case final error?) {
      throw error;
    }
  }

  @override
  Future<void> stop() async {
    stopCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
    await readingController.close();
  }

  @override
  Widget buildPreview() => const SizedBox.shrink();
}
