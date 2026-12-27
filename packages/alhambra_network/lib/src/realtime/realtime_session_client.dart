import 'dart:async';
import 'dart:convert';

import 'protocol_message.dart';
import 'realtime_send_queue.dart';
import '../websocket/websocket_client.dart';

/// Reserved protocol message kinds used during session establishment/liveness.
abstract final class RealtimeSystemMessageKind {
  static const hello = 'system.hello';
  static const ready = 'system.ready';
  static const ping = 'system.ping';
  static const pong = 'system.pong';
}

/// Session-level lifecycle, distinct from the underlying socket lifecycle.
enum RealtimeSessionState {
  disconnected,
  connecting,
  negotiating,
  ready,
  closing,
  closed,
  failed,
}

/// Events exposed by [RealtimeSessionClient].
sealed class RealtimeSessionEvent {
  const RealtimeSessionEvent();
}

final class RealtimeSessionReady extends RealtimeSessionEvent {
  const RealtimeSessionReady(this.protocolVersion);
  final int protocolVersion;
}

final class RealtimeSessionMessage extends RealtimeSessionEvent {
  const RealtimeSessionMessage(this.message);
  final RealtimeMessage message;
}

final class RealtimeSessionClosed extends RealtimeSessionEvent {
  const RealtimeSessionClosed();
}

final class RealtimeSessionFailure extends RealtimeSessionEvent {
  const RealtimeSessionFailure(this.error);
  final Object error;
}

/// Negotiates a protocol session over an existing [WebSocketClient].
///
/// Wire handshake:
/// - client sends `system.hello` with `supported_protocol_versions`;
/// - server replies `system.ready` with the selected `protocol_version`.
///
/// Heartbeats use `system.ping`/`system.pong` with an opaque `ping_id`.
/// A successful socket connection alone never makes this session ready.
final class RealtimeSessionClient {
  RealtimeSessionClient({
    required WebSocketClient socket,
    RealtimeMessageCodec codec = const JsonRealtimeMessageCodec(),
    this.handshakeTimeout = const Duration(seconds: 10),
    this.heartbeatInterval = const Duration(seconds: 30),
    this.heartbeatTimeout = const Duration(seconds: 10),
    this.maxInboundFrameBytes = 1024 * 1024,
    this.maxOutboundPendingMessages = 256,
    this.maxOutboundPendingBytes = 4 * 1024 * 1024,
    DateTime Function()? clock,
  })  : _socket = socket,
        _codec = codec,
        _clock = clock ?? DateTime.now {
    if (handshakeTimeout <= Duration.zero) {
      throw ArgumentError.value(handshakeTimeout, 'handshakeTimeout');
    }
    if (heartbeatInterval < Duration.zero) {
      throw ArgumentError.value(heartbeatInterval, 'heartbeatInterval');
    }
    if (heartbeatTimeout <= Duration.zero) {
      throw ArgumentError.value(heartbeatTimeout, 'heartbeatTimeout');
    }
    if (maxInboundFrameBytes < 1) {
      throw ArgumentError.value(maxInboundFrameBytes, 'maxInboundFrameBytes');
    }
    _outbound = RealtimeSendQueue(
      sender: _socket.send,
      maxPendingMessages: maxOutboundPendingMessages,
      maxPendingBytes: maxOutboundPendingBytes,
    );
  }

  final WebSocketClient _socket;
  final RealtimeMessageCodec _codec;
  final DateTime Function() _clock;
  final Duration handshakeTimeout;
  final Duration heartbeatInterval;
  final Duration heartbeatTimeout;
  final int maxInboundFrameBytes;
  final int maxOutboundPendingMessages;
  final int maxOutboundPendingBytes;
  late final RealtimeSendQueue _outbound;
  final StreamController<RealtimeSessionEvent> _events =
      StreamController<RealtimeSessionEvent>.broadcast();

  StreamSubscription<WebSocketEvent>? _socketSubscription;
  Completer<void>? _readyCompleter;
  Timer? _handshakeTimer;
  Timer? _heartbeatTimer;
  Timer? _pongTimer;
  RealtimeSessionState _state = RealtimeSessionState.disconnected;
  int _nextPingId = 0;
  String? _pendingPingId;

  RealtimeSessionState get state => _state;
  Stream<RealtimeSessionEvent> get events => _events.stream;

  /// Opens the socket and completes only after the server accepts a protocol
  /// version. A handshake timeout completes this future with a [TimeoutException].
  Future<void> connect(String url) async {
    if (_state != RealtimeSessionState.disconnected &&
        _state != RealtimeSessionState.closed &&
        _state != RealtimeSessionState.failed) {
      throw StateError('Realtime session is already active.');
    }
    _cancelTimers();
    _state = RealtimeSessionState.connecting;
    _readyCompleter = Completer<void>();
    _socketSubscription = _socket.events.listen(
      _onSocketEvent,
      onError: _fail,
      onDone: () {
        if (_state != RealtimeSessionState.closing &&
            _state != RealtimeSessionState.closed &&
            _state != RealtimeSessionState.failed) {
          _fail(StateError('WebSocket event stream ended unexpectedly.'));
        }
      },
    );

    try {
      await _socket.connect(url);
      await _readyCompleter!.future;
    } catch (error) {
      if (_state != RealtimeSessionState.failed) {
        await _fail(error);
      }
      rethrow;
    }
  }

  /// Sends an application message only after protocol negotiation succeeds.
  Future<void> send(RealtimeMessage message) async {
    if (_state != RealtimeSessionState.ready) {
      throw StateError('Realtime session is not ready.');
    }
    if (message.kind.startsWith('system.')) {
      throw ArgumentError.value(
        message.kind,
        'message.kind',
        'The system namespace is reserved.',
      );
    }
    await _outbound.enqueue(_codec.encode(message));
  }

  Future<void> close() async {
    if (_state == RealtimeSessionState.closed) return;
    if (_state == RealtimeSessionState.closing) return;
    _state = RealtimeSessionState.closing;
    _cancelTimers();
    _outbound.discardPending();
    await _socketSubscription?.cancel();
    _socketSubscription = null;
    try {
      await _socket.close();
    } finally {
      _state = RealtimeSessionState.closed;
      if (!(_readyCompleter?.isCompleted ?? true)) {
        _readyCompleter!.completeError(
          StateError('Realtime session closed before becoming ready.'),
        );
      }
      _events.add(const RealtimeSessionClosed());
    }
  }

  Future<void> dispose() async {
    await close();
    _outbound.close();
    await _events.close();
  }

  void _onSocketEvent(WebSocketEvent event) {
    if (event is WebSocketConnected) {
      if (_state != RealtimeSessionState.connecting) return;
      _state = RealtimeSessionState.negotiating;
      _handshakeTimer = Timer(handshakeTimeout, () {
        _fail(TimeoutException('Realtime protocol handshake timed out.'));
      });
      final hello = RealtimeMessage(
        messageId: 'hello-${_clock().microsecondsSinceEpoch}',
        kind: RealtimeSystemMessageKind.hello,
        sentAt: _clock().toUtc(),
        payload: const {
          'supported_protocol_versions': [realtimeProtocolVersion],
        },
      );
      unawaited(_outbound.enqueue(_codec.encode(hello)).catchError((Object error) {
        unawaited(_fail(error));
      }));
      return;
    }
    if (event is WebSocketMessage) {
      _handleFrame(event.data);
      return;
    }
    if (event is WebSocketError) {
      _fail(event.error);
      return;
    }
    if (event is WebSocketDisconnected &&
        _state != RealtimeSessionState.closing &&
        _state != RealtimeSessionState.closed &&
        _state != RealtimeSessionState.failed) {
      _fail(StateError('WebSocket disconnected before session close.'));
    }
  }

  void _handleFrame(Object data) {
    if (data is! String) {
      _fail(const FormatException('Realtime protocol expects text JSON frames.'));
      return;
    }
    if (utf8.encode(data).length > maxInboundFrameBytes) {
      _fail(const FormatException('Realtime frame exceeds the configured byte limit.'));
      return;
    }
    late final RealtimeMessage message;
    try {
      message = _codec.decode(data);
    } catch (error) {
      _fail(error);
      return;
    }

    if (_state == RealtimeSessionState.negotiating) {
      if (message.kind != RealtimeSystemMessageKind.ready) {
        _fail(StateError('Expected system.ready during handshake.'));
        return;
      }
      final selected = message.payload?['protocol_version'];
      if (selected is! int || selected != realtimeProtocolVersion) {
        _fail(StateError('Server selected an unsupported protocol version.'));
        return;
      }
      _handshakeTimer?.cancel();
      _handshakeTimer = null;
      _state = RealtimeSessionState.ready;
      if (!(_readyCompleter?.isCompleted ?? true)) {
        _readyCompleter!.complete();
      }
      _events.add(RealtimeSessionReady(selected));
      _scheduleHeartbeat();
      return;
    }

    if (_state != RealtimeSessionState.ready) {
      _fail(StateError('Received a frame outside an active session.'));
      return;
    }
    if (message.kind == RealtimeSystemMessageKind.ping) {
      final pingId = message.payload?['ping_id'];
      if (pingId is! String || pingId.isEmpty) {
        _fail(const FormatException('system.ping requires a ping_id.'));
        return;
      }
      _sendSystemMessage(RealtimeSystemMessageKind.pong, {'ping_id': pingId});
      return;
    }
    if (message.kind == RealtimeSystemMessageKind.pong) {
      final pingId = message.payload?['ping_id'];
      if (pingId is String && pingId == _pendingPingId) {
        _pendingPingId = null;
        _pongTimer?.cancel();
        _pongTimer = null;
        _scheduleHeartbeat();
      }
      return;
    }
    if (message.kind.startsWith('system.')) {
      _fail(StateError('Unexpected reserved system message: ${message.kind}'));
      return;
    }
    _events.add(RealtimeSessionMessage(message));
  }

  void _scheduleHeartbeat() {
    _heartbeatTimer?.cancel();
    if (_state != RealtimeSessionState.ready ||
        heartbeatInterval == Duration.zero) {
      return;
    }
    _heartbeatTimer = Timer(heartbeatInterval, () {
      if (_state != RealtimeSessionState.ready) return;
      final pingId = (++_nextPingId).toString();
      _pendingPingId = pingId;
      _sendSystemMessage(RealtimeSystemMessageKind.ping, {'ping_id': pingId});
      _pongTimer = Timer(heartbeatTimeout, () {
        _fail(TimeoutException('Realtime heartbeat response timed out.'));
      });
    });
  }

  void _sendSystemMessage(String kind, Map<String, Object?> payload) {
    final message = RealtimeMessage(
      messageId: 'system-${_clock().microsecondsSinceEpoch}-$_nextPingId',
      kind: kind,
      sentAt: _clock().toUtc(),
      payload: payload,
    );
    unawaited(_outbound.enqueue(_codec.encode(message)).catchError((Object error) {
      unawaited(_fail(error));
    }));
  }

  Future<void> _fail(Object error) async {
    if (_state == RealtimeSessionState.failed ||
        _state == RealtimeSessionState.closed ||
        _state == RealtimeSessionState.closing) {
      return;
    }
    _state = RealtimeSessionState.failed;
    _cancelTimers();
    _outbound.discardPending();
    _events.add(RealtimeSessionFailure(error));
    if (!(_readyCompleter?.isCompleted ?? true)) {
      _readyCompleter!.completeError(error);
    }
    await _socketSubscription?.cancel();
    _socketSubscription = null;
    try {
      await _socket.close();
    } catch (_) {
      // Preserve the original protocol/liveness failure.
    }
  }

  void _cancelTimers() {
    _handshakeTimer?.cancel();
    _handshakeTimer = null;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _pongTimer?.cancel();
    _pongTimer = null;
    _pendingPingId = null;
  }
}
