import 'dart:async';

import 'websocket_client.dart';

/// Minimal socket handle supplied by a platform-specific connector.
///
/// Native hosts may wrap `dart:io`; web hosts may wrap
/// `dart:html`/a browser channel package. The core package stays pure Dart.
abstract interface class WebSocketConnection {
  Stream<Object?> get incoming;
  void send(Object data);
  Future<void> close({int? code, String? reason});
}

/// Creates a platform-appropriate WebSocket connection.
///
/// Authentication belongs in [headers] supplied by the host. Implementations
/// must not move credentials into URL query parameters.
abstract interface class WebSocketConnector {
  Future<WebSocketConnection> connect(
    Uri uri, {
    Map<String, String> headers = const {},
  });
}

/// Lifecycle of [WebSocketTransportClient].
enum WebSocketTransportState {
  disconnected,
  connecting,
  connected,
  closing,
  closed,
}

/// Adapter that turns an injected socket connection into [WebSocketClient].
///
/// This class deliberately does not implement reconnect, replay, heartbeat,
/// authentication refresh, or durable delivery. Those policies require host
/// and server coordination and must not be inferred from a live socket.
final class WebSocketTransportClient implements WebSocketClient {
  WebSocketTransportClient({
    required WebSocketConnector connector,
    Map<String, String> headers = const {},
  })  : _connector = connector,
        _headers = Map.unmodifiable(headers);

  final WebSocketConnector _connector;
  final Map<String, String> _headers;
  final StreamController<WebSocketEvent> _events =
      StreamController<WebSocketEvent>.broadcast();

  WebSocketConnection? _connection;
  StreamSubscription<Object?>? _incomingSubscription;
  WebSocketTransportState _state = WebSocketTransportState.disconnected;
  bool _disconnectEmitted = false;

  WebSocketTransportState get state => _state;

  @override
  Stream<WebSocketEvent> get events => _events.stream;

  @override
  Future<void> connect(String url) async {
    if (_state == WebSocketTransportState.connecting ||
        _state == WebSocketTransportState.connected ||
        _state == WebSocketTransportState.closing) {
      throw StateError('WebSocket client is already active.');
    }
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'ws' && uri.scheme != 'wss') ||
        uri.host.isEmpty) {
      throw ArgumentError.value(url, 'url', 'Expected a ws:// or wss:// URI.');
    }

    _state = WebSocketTransportState.connecting;
    _disconnectEmitted = false;
    try {
      final connection = await _connector.connect(uri, headers: _headers);
      if (_state != WebSocketTransportState.connecting) {
        await connection.close();
        return;
      }
      _connection = connection;
      _state = WebSocketTransportState.connected;
      _events.add(const WebSocketConnected());
      _incomingSubscription = connection.incoming.listen(
        (data) => _events.add(WebSocketMessage(data ?? '')),
        onError: (Object error, StackTrace stack) {
          _events.add(WebSocketError(error));
        },
        onDone: () {
          _connection = null;
          _state = WebSocketTransportState.disconnected;
          _emitDisconnected();
        },
        cancelOnError: false,
      );
    } catch (error) {
      _state = WebSocketTransportState.disconnected;
      _events.add(WebSocketError(error));
      rethrow;
    }
  }

  @override
  Future<void> send(Object message) async {
    final connection = _connection;
    if (_state != WebSocketTransportState.connected || connection == null) {
      throw StateError('WebSocket client is not connected.');
    }
    try {
      connection.send(message);
    } catch (error) {
      _events.add(WebSocketError(error));
      rethrow;
    }
  }

  @override
  Future<void> close() async {
    if (_state == WebSocketTransportState.closed ||
        _state == WebSocketTransportState.disconnected) {
      _state = WebSocketTransportState.closed;
      return;
    }
    if (_state == WebSocketTransportState.closing) return;
    _state = WebSocketTransportState.closing;
    final subscription = _incomingSubscription;
    _incomingSubscription = null;
    await subscription?.cancel();
    final connection = _connection;
    _connection = null;
    try {
      await connection?.close();
    } finally {
      _state = WebSocketTransportState.closed;
      _emitDisconnected();
    }
  }

  void _emitDisconnected() {
    if (_disconnectEmitted) return;
    _disconnectEmitted = true;
    _events.add(const WebSocketDisconnected());
  }

  /// Releases the event stream after the client is no longer needed.
  Future<void> dispose() async {
    await close();
    await _events.close();
  }
}
