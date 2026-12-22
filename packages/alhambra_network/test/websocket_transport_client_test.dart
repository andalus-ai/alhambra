import 'dart:async';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

final class _Connection implements WebSocketConnection {
  final StreamController<Object?> controller =
      StreamController<Object?>.broadcast();
  final List<Object> sent = [];
  bool closed = false;

  @override
  Stream<Object?> get incoming => controller.stream;

  @override
  void send(Object data) => sent.add(data);

  @override
  Future<void> close({int? code, String? reason}) async {
    closed = true;
    await controller.close();
  }
}

final class _Connector implements WebSocketConnector {
  final _Connection connection = _Connection();
  Uri? uri;
  Map<String, String>? headers;

  @override
  Future<WebSocketConnection> connect(
    Uri uri, {
    Map<String, String> headers = const {},
  }) async {
    this.uri = uri;
    this.headers = headers;
    return connection;
  }
}

void main() {
  group('WebSocketTransportClient', () {
    test('validates URL before opening a connection', () async {
      final connector = _Connector();
      final client = WebSocketTransportClient(connector: connector);

      await expectLater(
        client.connect('https://example.com/socket'),
        throwsArgumentError,
      );
      expect(connector.uri, isNull);
      await client.dispose();
    });

    test('connects with host-provided headers and emits lifecycle events',
        () async {
      final connector = _Connector();
      final client = WebSocketTransportClient(
        connector: connector,
        headers: const {'Authorization': 'Bearer host-token'},
      );
      final events = <WebSocketEvent>[];
      final subscription = client.events.listen(events.add);

      await client.connect('wss://example.com/realtime');
      expect(client.state, WebSocketTransportState.connected);
      expect(connector.uri?.scheme, 'wss');
      expect(connector.headers?['Authorization'], 'Bearer host-token');
      expect(events.whereType<WebSocketConnected>(), hasLength(1));

      connector.connection.controller.add('server-frame');
      await Future<void>.delayed(Duration.zero);
      expect(events.whereType<WebSocketMessage>().single.data, 'server-frame');

      await client.send('client-frame');
      expect(connector.connection.sent, ['client-frame']);

      await client.close();
      expect(client.state, WebSocketTransportState.closed);
      expect(connector.connection.closed, isTrue);
      expect(events.whereType<WebSocketDisconnected>(), hasLength(1));
      await subscription.cancel();
      await client.dispose();
    });

    test('rejects send while disconnected', () async {
      final client = WebSocketTransportClient(connector: _Connector());
      await expectLater(client.send('frame'), throwsStateError);
      await client.dispose();
    });

    test('rejects a second active connection', () async {
      final client = WebSocketTransportClient(connector: _Connector());
      await client.connect('ws://localhost/socket');
      await expectLater(
        client.connect('ws://localhost/other'),
        throwsStateError,
      );
      await client.dispose();
    });

    test('remote stream completion emits disconnect once', () async {
      final connector = _Connector();
      final client = WebSocketTransportClient(connector: connector);
      final events = <WebSocketEvent>[];
      final subscription = client.events.listen(events.add);

      await client.connect('ws://localhost/socket');
      await connector.connection.controller.close();
      await Future<void>.delayed(Duration.zero);

      expect(client.state, WebSocketTransportState.disconnected);
      expect(events.whereType<WebSocketDisconnected>(), hasLength(1));
      await client.close();
      expect(events.whereType<WebSocketDisconnected>(), hasLength(1));
      await subscription.cancel();
      await client.dispose();
    });
  });
}
