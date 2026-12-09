import 'package:alhambra_plugin_host/alhambra_plugin_host.dart';
import 'package:alhambra_plugin_host_services/alhambra_plugin_host_services.dart';
import 'package:alhambra_services/alhambra_services.dart';
import 'package:test/test.dart';

void main() {
  late InMemoryEventBus eventBus;
  late PluginHostHealthTransitionPublisher publisher;

  setUp(() {
    eventBus = InMemoryEventBus();
    var nextId = 0;
    publisher = PluginHostHealthTransitionPublisher(
      eventBus: eventBus,
      eventIdGenerator: () => 'health-event-${++nextId}',
    );
  });

  tearDown(() async {
    await publisher.close();
    await eventBus.close();
  });

  test('first snapshot establishes baseline without publishing', () async {
    final events = <PluginHostHealthChangedEvent>[];
    final subscription =
        eventBus.subscribe<PluginHostHealthChangedEvent>().listen(events.add);

    final result = await publisher.observe(_snapshot());
    await Future<void>.delayed(Duration.zero);

    expect(result, isNull);
    expect(events, isEmpty);
    expect(publisher.lastPublishedSequence, 0);
    await subscription.cancel();
  });

  test('publishes only semantic changes and ignores timestamp/summary churn',
      () async {
    final events = <PluginHostHealthChangedEvent>[];
    final subscription =
        eventBus.subscribe<PluginHostHealthChangedEvent>().listen(events.add);

    await publisher.observe(_snapshot());
    final unchanged = await publisher.observe(
      _snapshot(
        at: DateTime.utc(2026, 1, 2),
        summary: 'A different explanatory message',
      ),
    );
    expect(unchanged, isNull);

    final changed = await publisher.observe(
      _snapshot(
        at: DateTime.utc(2026, 1, 3),
        status: PluginHostCheckStatus.degraded,
        ready: true,
      ),
    );
    await Future<void>.delayed(Duration.zero);

    expect(changed, isNotNull);
    expect(changed!.sequence, 1);
    expect(changed.eventId, 'health-event-1');
    expect(changed.type, PluginHostHealthChangedEvent.eventType);
    expect(changed.previous.status, PluginHostCheckStatus.healthy);
    expect(changed.current.status, PluginHostCheckStatus.degraded);
    expect(events, hasLength(1));
    expect(publisher.lastPublishedSequence, 1);
    await subscription.cancel();
  });

  test('serializes concurrent observations in invocation order', () async {
    await publisher.observe(_snapshot());
    final first = publisher.observe(
      _snapshot(status: PluginHostCheckStatus.degraded, ready: true),
    );
    final second = publisher.observe(
      _snapshot(
        status: PluginHostCheckStatus.unhealthy,
        ready: false,
        live: false,
        lifecycleState: PluginHostState.failed,
      ),
    );

    final results = await Future.wait([first, second]);
    expect(results.map((event) => event!.sequence), [1, 2]);
    expect(results[1]!.previous.status, PluginHostCheckStatus.degraded);
    expect(publisher.lastPublishedSequence, 2);
  });
}

PluginHostHealthSnapshot _snapshot({
  DateTime? at,
  PluginHostState lifecycleState = PluginHostState.running,
  bool live = true,
  bool ready = true,
  PluginHostCheckStatus status = PluginHostCheckStatus.healthy,
  String summary = 'Healthy',
}) {
  return PluginHostHealthSnapshot(
    capturedAt: at ?? DateTime.utc(2026, 1, 1),
    lifecycleState: lifecycleState,
    live: live,
    ready: ready,
    status: status,
    contributors: [
      PluginHostHealthCheck(
        id: 'database',
        status: status,
        summary: summary,
      ),
    ],
  );
}
