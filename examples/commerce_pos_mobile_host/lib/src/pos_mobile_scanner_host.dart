import 'dart:async';

import 'package:commerce_pos_hardware_mobile_adapter/commerce_pos_hardware_mobile_adapter.dart';
import 'package:commerce_pos_hardware_plugin/commerce_pos_hardware_plugin.dart';
import 'package:material_ui/material_ui.dart';

/// Host-owned composition for an explicitly selected mobile camera scanner.
final class POSMobileHardwareComposition {
  POSMobileHardwareComposition({MobilePOSBarcodeScanner? scanner})
    : scanner = scanner ?? MobilePOSBarcodeScanner();

  final MobilePOSBarcodeScanner scanner;

  /// Inject this into the existing POS/plugin composition root.
  POSHardwareAdapters get adapters =>
      POSHardwareAdapters(barcodeScanner: scanner);

  Future<void> dispose() => scanner.dispose();
}

/// A focused host view demonstrating permission timing and lifecycle ownership.
///
/// The preview is always mounted before the user can start scanning. Camera
/// capture begins only from the explicit button action. Resuming the app never
/// resumes capture automatically.
final class POSMobileScannerHostView extends StatefulWidget {
  const POSMobileScannerHostView({
    required this.composition,
    super.key,
    this.onScan,
    this.onFailure,
  });

  final POSMobileHardwareComposition composition;
  final ValueChanged<POSBarcodeScan>? onScan;
  final ValueChanged<MobilePOSBarcodeScannerException>? onFailure;

  @override
  State<POSMobileScannerHostView> createState() =>
      _POSMobileScannerHostViewState();
}

enum _ScannerSessionState {
  idle,
  starting,
  scanning,
  stopping,
  paused,
  failed,
  reopenRequired,
}

class _POSMobileScannerHostViewState extends State<POSMobileScannerHostView>
    with WidgetsBindingObserver {
  StreamSubscription<POSBarcodeScan>? _scanSubscription;
  _ScannerSessionState _sessionState = _ScannerSessionState.idle;
  bool _foreground =
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  int _lifecycleGeneration = 0;
  int _compositionGeneration = 0;
  Future<void>? _lifecycleStopFuture;
  Future<void>? _cameraStopFuture;
  Future<void> _compositionDisposalTail = Future<void>.value();
  bool _compositionDisposalFailed = false;
  MobilePOSBarcodeScanner? _cameraStopOwner;
  String? _status;
  MobilePOSBarcodeScanner get _scanner => widget.composition.scanner;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _listenToScans();
  }

  void _listenToScans() {
    final compositionGeneration = _compositionGeneration;
    final scanner = _scanner;
    _scanSubscription = scanner.scans.listen(
      (scan) {
        if (!mounted || compositionGeneration != _compositionGeneration) {
          return;
        }
        widget.onScan?.call(scan);
        if (mounted) {
          setState(() => _status = 'Barcode received');
        }
      },
      onError: (error, stackTrace) {
        if (compositionGeneration != _compositionGeneration) {
          return;
        }
        unawaited(
          _handleStreamError(error, stackTrace, scanner, compositionGeneration),
        );
      },
    );
  }

  @override
  void didUpdateWidget(covariant POSMobileScannerHostView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.composition != widget.composition) {
      _compositionGeneration++;
      // Pending operations belong to the old scanner and must not coalesce
      // with stop requests for the replacement composition.
      _lifecycleStopFuture = null;
      _cameraStopFuture = null;
      _cameraStopOwner = null;
      unawaited(_scanSubscription?.cancel());
      _enqueueCompositionDisposal(oldWidget.composition);
      _listenToScans();
      _sessionState = _ScannerSessionState.idle;
      _status = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    // Fence an in-flight start even if the app resumes before it completes.
    // A foreground boolean alone would miss a pause/resume round trip.
    if (!_foreground) {
      _lifecycleGeneration++;
    }
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(_stopForLifecycle());
    }
    // App resume deliberately does not start the camera.
  }

  Future<void> _startFromUserAction() async {
    if (!_foreground) {
      return;
    }
    if (_sessionState == _ScannerSessionState.starting ||
        _sessionState == _ScannerSessionState.scanning ||
        _sessionState == _ScannerSessionState.stopping ||
        _sessionState == _ScannerSessionState.reopenRequired) {
      return;
    }
    final scanner = _scanner;
    final compositionGenerationAtStart = _compositionGeneration;
    final lifecycleGenerationAtStart = _lifecycleGeneration;
    setState(() {
      _sessionState = _ScannerSessionState.starting;
      _status = 'Requesting camera access…';
    });
    try {
      // A replacement composition may render immediately, but it must not
      // acquire the native camera until every prior composition is disposed.
      await _compositionDisposalTail;
      if (!mounted || compositionGenerationAtStart != _compositionGeneration) {
        return;
      }
      if (_compositionDisposalFailed) {
        setState(() {
          _sessionState = _ScannerSessionState.reopenRequired;
          _status = 'Unable to release the previous camera. Close and reopen the scanner.';
        });
        return;
      }
      if (!_foreground || lifecycleGenerationAtStart != _lifecycleGeneration ||
          _sessionState != _ScannerSessionState.starting) {
        return;
      }
      await scanner.start();
      if (!mounted || compositionGenerationAtStart != _compositionGeneration) {
        await _stopCapturedScanner(scanner);
        return;
      }
      // Lifecycle/stream-error handling owns cleanup after invalidating this
      // start. Do not publish scanning or overwrite its stopping state.
      if (!_foreground || lifecycleGenerationAtStart != _lifecycleGeneration ||
          _sessionState != _ScannerSessionState.starting) {
        return;
      }
      setState(() {
        _sessionState = _ScannerSessionState.scanning;
        _status = 'Scanning';
      });
    } on MobilePOSBarcodeScannerException catch (error) {
      if (!mounted || compositionGenerationAtStart != _compositionGeneration) {
        return;
      }
      widget.onFailure?.call(error);
      if (_sessionState == _ScannerSessionState.stopping) {
        return;
      }
      setState(() {
        _sessionState = _ScannerSessionState.failed;
        _status = _messageFor(error.code);
      });
    } catch (_) {
      if (!mounted || compositionGenerationAtStart != _compositionGeneration) {
        return;
      }
      if (_sessionState == _ScannerSessionState.stopping) {
        return;
      }
      setState(() {
        _sessionState = _ScannerSessionState.failed;
        _status = 'Scanner unavailable';
      });
    }
  }

  Future<void> _stopFromUserAction() async {
    final scanner = _scanner;
    final compositionGeneration = _compositionGeneration;
    setState(() {
      _sessionState = _ScannerSessionState.stopping;
      _status = 'Stopping camera…';
    });
    try {
      await _stopCapturedScanner(scanner);
      if (!mounted || compositionGeneration != _compositionGeneration) {
        return;
      }
      setState(() {
        _sessionState = _foreground
            ? _ScannerSessionState.idle
            : _ScannerSessionState.paused;
        _status = _foreground
            ? 'Scanning stopped'
            : 'Paused — tap Start to scan again';
      });
    } catch (_) {
      if (!mounted || compositionGeneration != _compositionGeneration) {
        return;
      }
      setState(() {
        _sessionState = _ScannerSessionState.reopenRequired;
        _status = 'Unable to stop the camera. Close and reopen the scanner.';
      });
      return;
    }
  }

  /// Owns every host-requested camera stop for the captured scanner.
  ///
  /// User stops, lifecycle transitions, stream failures and stale-start
  /// cleanup may arrive together. They must observe one native stop result,
  /// rather than racing independent calls against the adapter queue.
  Future<void> _stopCapturedScanner(MobilePOSBarcodeScanner scanner) {
    final pending = _cameraStopFuture;
    if (pending != null && identical(_cameraStopOwner, scanner)) {
      return pending;
    }

    _cameraStopOwner = scanner;
    late final Future<void> trackedStop;
    trackedStop = Future<void>.sync(scanner.stop).whenComplete(() {
      if (identical(_cameraStopFuture, trackedStop)) {
        _cameraStopFuture = null;
        _cameraStopOwner = null;
      }
    });
    _cameraStopFuture = trackedStop;
    return trackedStop;
  }

  Future<void> _stopForLifecycle() {
    final existing = _lifecycleStopFuture;
    if (existing != null) {
      return existing;
    }
    if (_sessionState != _ScannerSessionState.scanning &&
        _sessionState != _ScannerSessionState.starting) {
      return Future<void>.value();
    }

    final scanner = _scanner;
    final compositionGeneration = _compositionGeneration;

    // Publish the paused state immediately. Native camera shutdown may take
    // time, but the user must not be left looking at a stale Stop action.
    setState(() {
      _sessionState = _ScannerSessionState.stopping;
      _status = 'Pausing camera…';
    });

    final stop = () async {
      try {
        await _stopCapturedScanner(scanner);
      } catch (_) {
        // Never expose native error text or claim that capture is safely idle.
        if (!mounted || compositionGeneration != _compositionGeneration) {
          return;
        }
        setState(() {
          _sessionState = _ScannerSessionState.reopenRequired;
          _status = 'Unable to stop the camera. Close and reopen the scanner.';
        });
        return;
      }
      if (!mounted || compositionGeneration != _compositionGeneration) {
        return;
      }
      setState(() {
        _sessionState = _ScannerSessionState.paused;
        _status = 'Paused — tap Start to scan again';
      });
    }();

    late final Future<void> trackedStop;
    trackedStop = stop.whenComplete(() {
      if (identical(_lifecycleStopFuture, trackedStop)) {
        _lifecycleStopFuture = null;
      }
    });
    _lifecycleStopFuture = trackedStop;
    return trackedStop;
  }

  Future<void> _handleStreamError(
    Object error,
    StackTrace stackTrace,
    MobilePOSBarcodeScanner scanner,
    int compositionGeneration,
  ) async {
    if (!mounted || compositionGeneration != _compositionGeneration) {
      return;
    }
    // Invalidate a start that may still be awaiting native camera startup.
    // A stream failure ends this scan session; recovery requires a fresh tap.
    _lifecycleGeneration++;
    if (_sessionState != _ScannerSessionState.stopping) {
      setState(() {
        _sessionState = _ScannerSessionState.stopping;
        _status = 'Recovering scanner…';
      });
    }
    final message = error is MobilePOSBarcodeScannerException
        ? _messageFor(error.code)
        : 'Scanner unavailable';
    if (error is MobilePOSBarcodeScannerException) {
      widget.onFailure?.call(error);
    }
    try {
      await _stopCapturedScanner(scanner);
    } catch (_) {
      if (!mounted || compositionGeneration != _compositionGeneration) {
        return;
      }
      setState(() {
        _sessionState = _ScannerSessionState.reopenRequired;
        _status = 'Unable to stop the camera. Close and reopen the scanner.';
      });
      return;
    }
    if (!mounted || compositionGeneration != _compositionGeneration) {
      return;
    }
    setState(() {
      _sessionState = _ScannerSessionState.failed;
      _status = message;
    });
  }

  String _messageFor(MobilePOSBarcodeScannerFailure code) => switch (code) {
    MobilePOSBarcodeScannerFailure.permissionDenied =>
      'Camera permission denied. Enable camera access in system settings.',
    MobilePOSBarcodeScannerFailure.unsupported =>
      'Camera scanning is not supported on this device.',
    MobilePOSBarcodeScannerFailure.previewNotMounted =>
      'Scanner preview is not ready. Reopen the scan view and try again.',
    MobilePOSBarcodeScannerFailure.busy =>
      'Camera is busy. Wait a moment and try again.',
    MobilePOSBarcodeScannerFailure.disposed =>
      'Scanner is no longer available. Reopen this POS view.',
    MobilePOSBarcodeScannerFailure.unknown =>
      'Unable to start the camera. Check camera access and try again.',
  };

  /// Queues composition release so camera ownership never overlaps across
  /// replacements. A failed release is remembered and blocks later starts.
  Future<void> _enqueueCompositionDisposal(
    POSMobileHardwareComposition composition,
  ) {
    _compositionDisposalTail = _compositionDisposalTail.then((_) async {
      try {
        await composition.dispose();
      } catch (_) {
        _compositionDisposalFailed = true;
      }
    });
    return _compositionDisposalTail;
  }

  @override
  void dispose() {
    _compositionGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_scanSubscription?.cancel());
    // Include the current composition in the same ordered release queue.
    unawaited(_enqueueCompositionDisposal(widget.composition));
    super.dispose();
  }

  VoidCallback? get _scanButtonAction {
    if (!_foreground) {
      return null;
    }
    if (_sessionState == _ScannerSessionState.starting ||
        _sessionState == _ScannerSessionState.stopping ||
        _sessionState == _ScannerSessionState.reopenRequired) {
      return null;
    }
    if (_sessionState == _ScannerSessionState.scanning) {
      return _stopFromUserAction;
    }
    return _startFromUserAction;
  }

  String get _scanButtonLabel {
    if (_sessionState == _ScannerSessionState.reopenRequired) {
      return 'Close and reopen scanner';
    }
    if (_sessionState == _ScannerSessionState.starting) {
      return 'Starting…';
    }
    if (_sessionState == _ScannerSessionState.stopping) {
      return 'Stopping…';
    }
    if (_sessionState == _ScannerSessionState.scanning) {
      return 'Stop scanning';
    }
    return 'Start scanning';
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      // Reserve most of the host height for the controls and status. A camera
      // preview must not consume the full viewport on landscape/tablet layouts.
      final previewHeight = constraints.maxHeight.isFinite
          ? constraints.maxHeight * 0.38
          : 240.0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: previewHeight,
            child: Center(
              child: AspectRatio(
                aspectRatio: 4 / 3,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _scanner.preview,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(_status ?? 'Camera is idle'),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _scanButtonAction,
            icon: Icon(
              _sessionState == _ScannerSessionState.scanning
                  ? Icons.stop
                  : Icons.qr_code_scanner,
            ),
            label: Text(_scanButtonLabel),
          ),
          const SizedBox(height: 8),
          const Text(
            'Camera access is requested only after you tap Start. '
            'Scanning pauses when this app leaves the foreground.',
          ),
        ],
      );
    },
  );
}
