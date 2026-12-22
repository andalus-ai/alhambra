import 'protocol_message.dart';

typedef RealtimeMessageHandler = Future<void> Function(
  RealtimeMessage message,
);

/// Minimal transport-independent dispatcher keyed by stable message kind.
///
/// Registration returns an idempotent disposer. Dispatch is sequential so
/// handler completion and failure are deterministic for a given message.
final class RealtimeDispatcher {
  final Map<String, Map<int, RealtimeMessageHandler>> _handlers = {};
  int _nextRegistrationId = 0;
  bool _disposed = false;

  int get registeredHandlerCount =>
      _handlers.values.fold<int>(0, (total, handlers) => total + handlers.length);

  void Function() register(
    String kind,
    RealtimeMessageHandler handler,
  ) {
    _ensureActive();
    if (kind.trim().isEmpty) {
      throw ArgumentError.value(kind, 'kind');
    }
    final id = ++_nextRegistrationId;
    (_handlers[kind] ??= {})[id] = handler;
    var removed = false;
    return () {
      if (removed) return;
      removed = true;
      final handlers = _handlers[kind];
      handlers?.remove(id);
      if (handlers != null && handlers.isEmpty) _handlers.remove(kind);
    };
  }

  Future<void> dispatch(RealtimeMessage message) async {
    _ensureActive();
    final handlers = List<RealtimeMessageHandler>.of(
      _handlers[message.kind]?.values ?? const [],
    );
    if (handlers.isEmpty) {
      throw const RealtimeProtocolException(
        code: RealtimeProtocolErrorCode.unsupportedMessageKind,
        message: 'No handler is registered for this message kind.',
      );
    }
    for (final handler in handlers) {
      await handler(message);
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _handlers.clear();
  }

  void _ensureActive() {
    if (_disposed) {
      throw StateError('RealtimeDispatcher has been disposed.');
    }
  }
}
