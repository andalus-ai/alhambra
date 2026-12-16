/// Server-Sent Event payload.
final class SseEvent {
  final String? id;
  final String? event;
  final String data;

  const SseEvent({
    this.id,
    this.event,
    required this.data,
  });

  @override
  bool operator ==(Object other) =>
      other is SseEvent &&
      other.id == id &&
      other.event == event &&
      other.data == data;

  @override
  int get hashCode => Object.hash(id, event, data);

  @override
  String toString() =>
      'SseEvent(event: $event, id: $id, data: ${data.length > 80 ? '${data.substring(0, 80)}…' : data})';
}

/// Contract for SSE-based streaming from server push endpoints.
abstract interface class SseClient {
  /// Opens an SSE connection to [url] and returns its event stream.
  Stream<SseEvent> connect(String url, {Map<String, String>? headers});
}


/// Incremental parser for the WHATWG Server-Sent Events line format.
/// Feed decoded lines in arrival order; call [close] at end-of-stream.
/// HTTP, byte decoding, cancellation and reconnect belong to the transport.
final class SseFrameParser {
  String? _lastEventId;
  String _eventType = '';
  final List<String> _data = <String>[];

  SseEvent? addLine(String line) {
    if (line.isEmpty) return _dispatch();
    if (line.startsWith(':')) return null;
    final separator = line.indexOf(':');
    final field = separator < 0 ? line : line.substring(0, separator);
    var value = separator < 0 ? '' : line.substring(separator + 1);
    if (value.startsWith(' ')) value = value.substring(1);
    switch (field) {
      case 'data':
        _data.add(value);
        break;
      case 'event':
        _eventType = value;
        break;
      case 'id':
        if (!value.contains(String.fromCharCode(0))) _lastEventId = value;
        break;
      case 'retry':
        // Reconnection policy belongs to the host.
        break;
    }
    return null;
  }

  SseEvent? close() => _dispatch();

  SseEvent? _dispatch() {
    if (_data.isEmpty) {
      _eventType = '';
      return null;
    }
    final event = SseEvent(
      id: _lastEventId,
      event: _eventType.isEmpty ? null : _eventType,
      data: _data.join(String.fromCharCode(10)),
    );
    _data.clear();
    _eventType = '';
    return event;
  }
}
