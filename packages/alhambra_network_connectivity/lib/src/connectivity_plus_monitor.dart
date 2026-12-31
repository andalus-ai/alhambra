import 'dart:async';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

/// [ConnectivityMonitor] implementation backed by `connectivity_plus`.
///
/// Translates [ConnectivityResult] values from the device into the
/// platform-neutral [ConnectivityStatus] enum used across Alhambra.
///
/// The optional source factory is intended for deterministic adapter tests
/// and controlled host integrations; production hosts should normally use the
/// default constructor.
///
/// Usage:
/// ```dart
/// final monitor = ConnectivityPlusMonitor();
/// monitor.status.listen((status) => print(status));
/// ```
final class ConnectivityPlusMonitor implements ConnectivityMonitor {
  final Future<List<ConnectivityResult>> Function() _checkConnectivity;
  final Stream<List<ConnectivityResult>> _connectivityChanges;
  final StreamController<ConnectivityStatus> _controller =
      StreamController<ConnectivityStatus>.broadcast();

  ConnectivityStatus _current = ConnectivityStatus.unknown;
  StreamSubscription<List<ConnectivityResult>>? _sub;
  bool _receivedChange = false;
  bool _disposed = false;

  /// Creates a monitor backed by the platform's connectivity plugin.
  factory ConnectivityPlusMonitor([Connectivity? connectivity]) {
    final source = connectivity ?? Connectivity();
    return ConnectivityPlusMonitor._(
      source.checkConnectivity,
      source.onConnectivityChanged,
    );
  }

  /// Creates a monitor with an injected connectivity source.
  ///
  /// This seam allows tests to exercise status mapping, event ordering and
  /// disposal without relying on a platform channel or external network.
  ConnectivityPlusMonitor.withSource({
    required Future<List<ConnectivityResult>> Function() checkConnectivity,
    required Stream<List<ConnectivityResult>> connectivityChanges,
  }) : this._(checkConnectivity, connectivityChanges);

  ConnectivityPlusMonitor._(
    this._checkConnectivity,
    this._connectivityChanges,
  ) {
    _sub = _connectivityChanges.listen(_handleChange);
    _seedCurrentStatus();
  }

  Future<void> _seedCurrentStatus() async {
    final results = await _checkConnectivity();
    // A change event is newer than the initial snapshot. Do not let a slow
    // initial query overwrite a state already delivered by the event stream.
    if (!_disposed && !_receivedChange) {
      _current = _map(results);
    }
  }

  void _handleChange(List<ConnectivityResult> results) {
    if (_disposed) return;
    _receivedChange = true;
    final next = _map(results);
    if (next == _current) return;
    _current = next;
    _controller.add(next);
  }

  static ConnectivityStatus _map(List<ConnectivityResult> results) {
    if (results.isEmpty ||
        results.every((result) => result == ConnectivityResult.none)) {
      return ConnectivityStatus.offline;
    }
    return ConnectivityStatus.online;
  }

  @override
  Stream<ConnectivityStatus> get status => _controller.stream;

  @override
  ConnectivityStatus get currentStatus => _current;

  /// Cancels the platform listener and closes the status stream.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    await _sub?.cancel();
    await _controller.close();
  }
}
