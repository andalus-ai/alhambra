import 'dart:async';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:ky_kitchen/ky_kitchen.dart';
import 'package:ky_kitchen_network/ky_kitchen_network.dart';
import 'package:test/test.dart';

void main() {
  test(
    'maps SSE frames to scope-bound wakeups without parsing payloads',
    () async {
      final controller = StreamController<SseEvent>();
      final client = _FakeSseClient(controller.stream);
      final port = SseKitchenTicketWakeupPort(
        client: client,
        endpoint: Uri.parse('https://api.example.test/kitchen/events'),
        trustedScopeId: 'tenant-a/workspace-1',
        headers: const {'Authorization': 'Bearer host-token'},
        clock: () => DateTime.utc(2026, 12, 15),
      );

      final received = port
          .watchWakeups(trustedScopeId: 'tenant-a/workspace-1')
          .toList();
      controller.add(
        const SseEvent(id: 'evt-1', data: '{"untrusted":"payload"}'),
      );
      await controller.close();

      final wakeups = await received;
      expect(client.url, 'https://api.example.test/kitchen/events');
      expect(client.headers, {'Authorization': 'Bearer host-token'});
      expect(wakeups, hasLength(1));
      expect(wakeups.single.trustedScopeId, 'tenant-a/workspace-1');
      expect(wakeups.single.transportEventId, 'evt-1');
      expect(wakeups.single.receivedAt, DateTime.utc(2026, 12, 15));
    },
  );

  test(
    'rejects a caller scope different from the configured trusted scope',
    () {
      final port = SseKitchenTicketWakeupPort(
        client: _FakeSseClient(const Stream.empty()),
        endpoint: Uri.parse('https://api.example.test/kitchen/events'),
        trustedScopeId: 'tenant-a',
      );
      expect(
        () => port.watchWakeups(trustedScopeId: 'tenant-b'),
        throwsArgumentError,
      );
    },
  );

  test('rejects insecure and credential-bearing endpoints', () {
    final client = _FakeSseClient(const Stream.empty());
    expect(
      () => SseKitchenTicketWakeupPort(
        client: client,
        endpoint: Uri.parse('ws://api.example.test/events'),
        trustedScopeId: 'tenant-a',
      ),
      throwsArgumentError,
    );
    expect(
      () => SseKitchenTicketWakeupPort(
        client: client,
        endpoint: Uri.parse('https://user:pass@api.example.test/events'),
        trustedScopeId: 'tenant-a',
      ),
      throwsArgumentError,
    );
  });

  test('propagates stream errors so the host can reconnect', () async {
    final controller = StreamController<SseEvent>();
    final port = SseKitchenTicketWakeupPort(
      client: _FakeSseClient(controller.stream),
      endpoint: Uri.parse('https://api.example.test/events'),
      trustedScopeId: 'tenant-a',
    );
    final done = expectLater(
      port.watchWakeups(trustedScopeId: 'tenant-a'),
      emitsError(isA<StateError>()),
    );
    controller.addError(StateError('network interrupted'));
    await done;
    await controller.close();
  });
}

class _FakeSseClient implements SseClient {
  _FakeSseClient(this.stream);
  final Stream<SseEvent> stream;
  String? url;
  Map<String, String>? headers;

  @override
  Stream<SseEvent> connect(String url, {Map<String, String>? headers}) {
    this.url = url;
    this.headers = headers;
    return stream;
  }
}
