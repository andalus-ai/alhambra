import 'dart:async';

import 'package:commerce_pos_hardware_plugin/commerce_pos_hardware_plugin.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:mobile_scanner/mobile_scanner.dart';

/// A decoded reading from a platform scanner, before it enters the POS port.
final class MobilePOSScannerReading {
  const MobilePOSScannerReading({
    required this.value,
    required this.symbology,
  });

  final String value;
  final String symbology;
}

/// The small seam between POS lifecycle handling and the camera plugin.
///
/// Tests can supply a fake driver without loading a platform camera plugin.
abstract interface class MobilePOSScannerDriver {
  Stream<MobilePOSScannerReading> get readings;

  Future<void> start();

  Future<void> stop();

  Future<void> dispose();

  /// Must return a widget that attaches the underlying controller to the tree.
  Widget buildPreview();
}

/// Camera-backed driver implemented with [mobile_scanner].
///
/// Constructing this object does not request permissions or start the camera.
/// The host must mount [buildPreview] before invoking [start].
final class MobileScannerPOSDriver implements MobilePOSScannerDriver {
  MobileScannerPOSDriver({
    MobileScannerController? controller,
  }) : _controller = controller ??
            MobileScannerController(
              autoStart: false,
              returnImage: false,
              detectionSpeed: DetectionSpeed.normal,
            );

  final MobileScannerController _controller;

  @override
  Stream<MobilePOSScannerReading> get readings =>
      _controller.barcodes.expand((capture) sync* {
        for (final barcode in capture.barcodes) {
          final value = barcode.rawValue;
          if (value == null || value.trim().isEmpty) {
            continue;
          }
          yield MobilePOSScannerReading(
            value: value,
            symbology: barcode.format.name,
          );
        }
      });

  @override
  Future<void> start() => _controller.start();

  @override
  Future<void> stop() => _controller.stop();

  @override
  Future<void> dispose() => _controller.dispose();

  @override
  Widget buildPreview() => MobileScanner(
        controller: _controller,
        useAppLifecycleState: false,
      );
}

/// POS barcode scanner port backed by an explicitly controlled mobile camera.
///
/// [start], [stop] and [dispose] are serialized. Repeated starts/stops are
/// idempotent. [preview] must be mounted before [start] is called.
final class MobilePOSBarcodeScanner implements POSBarcodeScannerPort {
  MobilePOSBarcodeScanner({
    MobilePOSScannerDriver? driver,
    DateTime Function()? clock,
  })  : _driver = driver ?? MobileScannerPOSDriver(),
        _clock = clock ?? DateTime.now;

  final MobilePOSScannerDriver _driver;
  final DateTime Function() _clock;

  Future<void> _tail = Future<void>.value();
  Future<void>? _disposeFuture;
  bool _running = false;
  bool _disposeRequested = false;
  bool _disposed = false;

  /// Mount this view in the host before calling [start].
  Widget get preview => _driver.buildPreview();

  @override
  Stream<POSBarcodeScan> get scans => _driver.readings
      .where(
        (reading) =>
            reading.value.trim().isNotEmpty &&
            reading.symbology.trim().isNotEmpty,
      )
      .transform<POSBarcodeScan>(
        StreamTransformer<MobilePOSScannerReading, POSBarcodeScan>.fromHandlers(
          handleData: (reading, sink) {
            sink.add(
              POSBarcodeScan(
                value: reading.value,
                symbology: reading.symbology,
                scannedAt: _clock(),
              ),
            );
          },
          handleError: (error, stackTrace, sink) {
            final failure = switch (error) {
              MobilePOSBarcodeScannerException failure => failure,
              MobileScannerException exception =>
                MobilePOSBarcodeScannerException.from(exception),
              MissingPluginException() =>
                const MobilePOSBarcodeScannerException(
                  MobilePOSBarcodeScannerFailure.unsupported,
                ),
              _ => const MobilePOSBarcodeScannerException(
                  MobilePOSBarcodeScannerFailure.unknown,
                ),
            };
            sink.addError(failure, stackTrace);
          },
        ),
      );

  @override
  Future<void> start() => _serialize(() async {
        if (_disposeRequested || _disposed) {
          throw StateError('The mobile barcode scanner has been disposed.');
        }
        if (_running) {
          return;
        }
        await _invokeDriver(_driver.start);
        _running = true;
      });

  @override
  Future<void> stop() => _serialize(() async {
        if (_disposed) {
          return;
        }
        if (!_running) {
          return;
        }
        await _invokeDriver(_driver.stop);
        _running = false;
      });

  /// Stops capture and releases camera resources. Safe to call more than once.
  Future<void> dispose() {
    final existing = _disposeFuture;
    if (existing != null) {
      return existing;
    }
    _disposeRequested = true;
    final future = _serialize(() async {
      try {
        if (_running) {
          await _invokeDriver(_driver.stop);
        }
      } finally {
        _running = false;
        _disposed = true;
        await _invokeDriver(_driver.dispose);
      }
    });
    _disposeFuture = future;
    return future;
  }

  Future<void> _invokeDriver(Future<void> Function() operation) async {
    try {
      await operation();
    } on MobileScannerException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        MobilePOSBarcodeScannerException.from(error),
        stackTrace,
      );
    } on MissingPluginException catch (_, stackTrace) {
      Error.throwWithStackTrace(
        const MobilePOSBarcodeScannerException(
          MobilePOSBarcodeScannerFailure.unsupported,
        ),
        stackTrace,
      );
    } on PlatformException catch (_, stackTrace) {
      Error.throwWithStackTrace(
        const MobilePOSBarcodeScannerException(
          MobilePOSBarcodeScannerFailure.unknown,
        ),
        stackTrace,
      );
    }
  }

  Future<void> _serialize(Future<void> Function() action) {
    final result = _tail.then((_) => action());
    // A failed operation must not poison the queue and block later cleanup.
    _tail = result.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    return result;
  }
}

/// Stable adapter error codes; raw platform messages are intentionally omitted.
enum MobilePOSBarcodeScannerFailure {
  permissionDenied,
  unsupported,
  previewNotMounted,
  busy,
  disposed,
  unknown,
}

/// Sanitized failure surfaced by [MobilePOSBarcodeScanner.start].
final class MobilePOSBarcodeScannerException implements Exception {
  const MobilePOSBarcodeScannerException(this.code);

  factory MobilePOSBarcodeScannerException.from(
    MobileScannerException exception,
  ) {
    final code = switch (exception.errorCode) {
      MobileScannerErrorCode.permissionDenied =>
        MobilePOSBarcodeScannerFailure.permissionDenied,
      MobileScannerErrorCode.unsupported =>
        MobilePOSBarcodeScannerFailure.unsupported,
      MobileScannerErrorCode.controllerNotAttached =>
        MobilePOSBarcodeScannerFailure.previewNotMounted,
      MobileScannerErrorCode.controllerInitializing ||
      MobileScannerErrorCode.controllerAlreadyInitialized =>
        MobilePOSBarcodeScannerFailure.busy,
      MobileScannerErrorCode.controllerDisposed =>
        MobilePOSBarcodeScannerFailure.disposed,
      _ => MobilePOSBarcodeScannerFailure.unknown,
    };
    return MobilePOSBarcodeScannerException(code);
  }

  final MobilePOSBarcodeScannerFailure code;

  @override
  String toString() => 'Mobile barcode scanner failure: ${code.name}';
}
