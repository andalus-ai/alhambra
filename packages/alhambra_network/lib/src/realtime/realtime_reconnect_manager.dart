import 'dart:async';
import 'dart:math' show Random;

import 'realtime_session_client.dart';

/// Creates a fresh session (and therefore a fresh socket) for each attempt.
typedef RealtimeSessionFactory = RealtimeSessionClient Function();

/// Optional host hook for waiting until connectivity is available again.
///
/// Implementations may wait for an OS connectivity signal. The core package
/// deliberately has no dependency on a platform connectivity plugin.
typedef RealtimeConnectivityGate = Future<void> Function();

/// Classifies failures that should not be retried.
typedef RealtimeRetryClassifier = bool Function(Object error);

enum RealtimeReconnectState {
  disconnected,
  connecting,
  waitingToRetry,
  ready,
  exhausted,
  disposed,
}

/// Bounded reconnection orchestration for [RealtimeSessionClient].
///
/// This manager reconnects the protocol session only. It never replays
/// application messages, restores subscriptions, or promises delivery.
final class RealtimeReconnectManager {
  RealtimeReconnectManager({
    required this.url,
    required RealtimeSessionFactory sessionFactory,
    this.maxReconnectAttempts = 5,
    this.baseRetryDelay = const Duration(milliseconds: 500),
    this.maxRetryDelay = const Duration(seconds: 30),
    Random? random,
    RealtimeConnectivityGate? connectivityGate,
    RealtimeRetryClassifier? shouldRetry,
  })  : _sessionFactory = sessionFactory,
        _random = random ?? Random(),
        _connectivityGate = connectivityGate,
        _shouldRetry = shouldRetry ?? _defaultShouldRetry {
    if (url.isEmpty) throw ArgumentError.value(url, 'url');
    if (maxReconnectAttempts < 0) {
      throw ArgumentError.value(maxReconnectAttempts, 'maxReconnectAttempts');
    }
    if (baseRetryDelay < Duration.zero) {
      throw ArgumentError.value(baseRetryDelay, 'baseRetryDelay');
    }
    if (maxRetryDelay < baseRetryDelay) {
      throw ArgumentError.value(maxRetryDelay, 'maxRetryDelay');
    }
  }

  final String url;
  final RealtimeSessionFactory _sessionFactory;
  final Random _random;
  final RealtimeConnectivityGate? _connectivityGate;
  final RealtimeRetryClassifier _shouldRetry;
  final int maxReconnectAttempts;
  final Duration baseRetryDelay;
  final Duration maxRetryDelay;
  final StreamController<RealtimeReconnectState> _states =
      StreamController<RealtimeReconnectState>.broadcast();

  RealtimeReconnectState _state = RealtimeReconnectState.disconnected;
  RealtimeSessionClient? _session;
  StreamSubscription<RealtimeSessionEvent>? _sessionSubscription;
  Timer? _retryTimer;
  Completer<void>? _retryWaiter;
  int _generation = 0;
  Completer<void> _generationCancelled = Completer<void>();
  int _reconnectAttempts = 0;
  bool _running = false;
  Object? _lastError;

  RealtimeReconnectState get state => _state;
  int get reconnectAttempts => _reconnectAttempts;
  Object? get lastError => _lastError;
  Stream<RealtimeReconnectState> get states => _states.stream;
  RealtimeSessionClient? get currentSession => _session;

  /// Starts the initial connection and completes when the first session is ready.
  ///
  /// If initial attempts are exhausted, completes with the last connection
  /// error. Later unexpected failures trigger bounded background recovery.
  Future<void> start() async {
    if (_state == RealtimeReconnectState.disposed) {
      throw StateError('Reconnect manager is disposed.');
    }
    if (_state == RealtimeReconnectState.ready) return;
    if (_running) throw StateError('Reconnect manager is already connecting.');
    _advanceGeneration();
    _reconnectAttempts = 0;
    await _runAttempts(_generation);
  }

  /// Stops retrying and closes the active session. The manager can be started
  /// again unless [dispose] has been called.
  Future<void> stop() async {
    if (_state == RealtimeReconnectState.disposed) return;
    _advanceGeneration();
    _cancelRetryWait();
    await _detachSession();
    _setState(RealtimeReconnectState.disconnected);
  }

  Future<void> dispose() async {
    if (_state == RealtimeReconnectState.disposed) return;
    _advanceGeneration();
    _cancelRetryWait();
    await _detachSession();
    _setState(RealtimeReconnectState.disposed);
    await _states.close();
  }

  Future<void> _runAttempts(int generation) async {
    if (_running || !_isCurrent(generation)) return;
    _running = true;
    try {
      while (_isCurrent(generation)) {
        _setState(RealtimeReconnectState.connecting);
        final session = _sessionFactory();
        _session = session;
        _sessionSubscription = session.events.listen(
          (event) => _onSessionEvent(event, generation),
        );
        try {
          await session.connect(url);
          if (!_isCurrent(generation)) {
            await _detachSession();
            return;
          }
          _reconnectAttempts = 0;
          _lastError = null;
          _setState(RealtimeReconnectState.ready);
          return;
        } catch (error) {
          _lastError = error;
          await _detachSession();
          if (!_isCurrent(generation)) return;
          if (!_shouldRetry(error) ||
              _reconnectAttempts >= maxReconnectAttempts) {
            _setState(RealtimeReconnectState.exhausted);
            Error.throwWithStackTrace(error, StackTrace.current);
          }
          _reconnectAttempts++;
          _setState(RealtimeReconnectState.waitingToRetry);
          await _waitBeforeRetry(generation, _retryDelay(_reconnectAttempts));
        }
      }
    } finally {
      _running = false;
    }
  }

  void _onSessionEvent(RealtimeSessionEvent event, int generation) {
    if (!_isCurrent(generation) || _state != RealtimeReconnectState.ready) {
      return;
    }
    Object? error;
    if (event is RealtimeSessionFailure) {
      error = event.error;
    } else if (event is RealtimeSessionClosed) {
      error = StateError('Realtime session closed unexpectedly.');
    }
    if (error == null) return;
    _lastError = error;
    // Invalidate callbacks from the failed session before starting recovery.
    _advanceGeneration();
    final nextGeneration = _generation;
    _setState(RealtimeReconnectState.waitingToRetry);
    unawaited(_recoverAfterEstablishedFailure(error, nextGeneration));
  }

  Future<void> _recoverAfterEstablishedFailure(
    Object error,
    int generation,
  ) async {
    await _detachSession();
    if (!_isCurrent(generation)) return;
    if (!_shouldRetry(error) || _reconnectAttempts >= maxReconnectAttempts) {
      _setState(RealtimeReconnectState.exhausted);
      return;
    }
    _reconnectAttempts++;
    await _waitBeforeRetry(generation, _retryDelay(_reconnectAttempts));
    if (!_isCurrent(generation)) return;
    try {
      await _runAttempts(generation);
    } catch (_) {
      // The manager exposes exhaustion and lastError as state; background
      // recovery must not leak an unhandled asynchronous error.
    }
  }

  Future<void> _waitBeforeRetry(int generation, Duration delay) async {
    if (!_isCurrent(generation)) return;
    final gate = _connectivityGate;
    if (gate != null) {
      await Future.any<void>([
        gate(),
        _generationCancelled.future,
      ]);
    }
    if (!_isCurrent(generation)) return;
    final completer = Completer<void>();
    _retryWaiter = completer;
    _retryTimer = Timer(delay, () {
      _retryTimer = null;
      _retryWaiter = null;
      if (!completer.isCompleted) completer.complete();
    });
    await completer.future;
  }

  Duration _retryDelay(int attempt) {
    var cap = baseRetryDelay.inMicroseconds;
    for (var i = 1; i < attempt && cap < maxRetryDelay.inMicroseconds; i++) {
      final maximum = maxRetryDelay.inMicroseconds;
      cap = cap > maximum ~/ 2 ? maximum : cap * 2;
    }
    if (cap > maxRetryDelay.inMicroseconds) {
      cap = maxRetryDelay.inMicroseconds;
    }
    if (cap == 0) return Duration.zero;
    // Full jitter: uniformly sample [0, capped exponential delay].
    return Duration(microseconds: (_random.nextDouble() * cap).floor());
  }

  void _advanceGeneration() {
    if (!_generationCancelled.isCompleted) {
      _generationCancelled.complete();
    }
    _generation++;
    _generationCancelled = Completer<void>();
  }

  void _cancelRetryWait() {
    _retryTimer?.cancel();
    _retryTimer = null;
    final waiter = _retryWaiter;
    _retryWaiter = null;
    if (waiter != null && !waiter.isCompleted) waiter.complete();
  }

  Future<void> _detachSession() async {
    await _sessionSubscription?.cancel();
    _sessionSubscription = null;
    final session = _session;
    _session = null;
    if (session != null) {
      try {
        await session.dispose();
      } catch (_) {
        // Preserve the connection/retry failure that caused detachment.
      }
    }
  }

  bool _isCurrent(int generation) =>
      generation == _generation &&
      _state != RealtimeReconnectState.disposed;

  void _setState(RealtimeReconnectState value) {
    if (_state == value) return;
    _state = value;
    if (!_states.isClosed) _states.add(value);
  }

  static bool _defaultShouldRetry(Object error) =>
      error is! ArgumentError && error is! FormatException;
}
