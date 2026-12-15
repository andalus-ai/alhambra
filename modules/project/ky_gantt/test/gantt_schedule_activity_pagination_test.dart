import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';

import 'package:ky_gantt/gantt/widgets/gantt_schedule_activity_panel.dart';
import 'support/gantt_schedule_activity_reader_conformance.dart';

void main() {
  testWidgets('first-page access denial is explicit', (tester) async {
    final reader = _PagedReader({
      null: const GanttScheduleActivityAccessDeniedException(),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(reader),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(projectId: 'project-1'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Access to schedule activity is not authorized'), findsOneWidget);
    expect(find.text('Refresh the host session or permissions before trying again.'),
        findsOneWidget);
    expect(find.text('Refresh activity feed'), findsOneWidget);
  });

  test('host reader passes reusable two-page conformance fixture', () async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(
        items: [_activity('new'), _activity('middle', minute: 1)],
        nextCursor: 'cursor-2',
        consistency: GanttScheduleActivityConsistency.snapshotConsistent,
        snapshotId: 'snapshot-42',
      ),
      'cursor-2': GanttScheduleActivityPage(
        items: [_activity('old', minute: 2)],
        consistency: GanttScheduleActivityConsistency.snapshotConsistent,
        snapshotId: 'snapshot-42',
      ),
    });

    await expectGanttScheduleActivityReaderConformance(
      reader: reader,
      projectId: 'project-conformance',
    );
  });

  test('conformance accepts descending event IDs for equal timestamps', () async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(
        items: [_activityAt('event-z'), _activityAt('event-m')],
        nextCursor: 'cursor-tie',
      ),
      'cursor-tie': GanttScheduleActivityPage(
        items: [_activityAt('event-a')],
      ),
    });

    await expectGanttScheduleActivityReaderConformance(
      reader: reader,
      projectId: 'project-equal-timestamps',
    );
  });

  test('conformance rejects ascending event IDs for equal timestamps', () async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(
        items: [_activityAt('event-a'), _activityAt('event-z')],
      ),
    });

    await expectLater(
      expectGanttScheduleActivityReaderConformance(
        reader: reader,
        projectId: 'project-invalid-tie-order',
      ),
      throwsA(isA<TestFailure>()),
    );
  });

  test('conformance rejects an ascending tie-break across page boundary', () async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(
        items: [_activityAt('event-a')],
        nextCursor: 'cursor-tie',
      ),
      'cursor-tie': GanttScheduleActivityPage(
        items: [_activityAt('event-z')],
      ),
    });

    await expectLater(
      expectGanttScheduleActivityReaderConformance(
        reader: reader,
        projectId: 'project-invalid-page-boundary',
      ),
      throwsA(isA<TestFailure>()),
    );
  });

  test('rejects a best-effort page that advertises a snapshot ID', () async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(
        items: [_activity('event-1')],
        snapshotId: 'not-a-snapshot',
      ),
    });
    final container = ProviderContainer(overrides: [
      ganttScheduleActivityReaderProvider.overrideWithValue(reader),
    ]);
    addTearDown(container.dispose);

    await expectLater(
      container.read(
        ganttHostScheduleActivityPageProvider(('project-1', null)).future,
      ),
      throwsA(isA<GanttScheduleActivityContractException>()),
    );
  });

  test('requires a snapshot ID for snapshot-consistent pages', () async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(
        items: [_activity('event-1')],
        consistency: GanttScheduleActivityConsistency.snapshotConsistent,
        nextCursor: 'cursor-2',
      ),
    });
    final container = ProviderContainer(overrides: [
      ganttScheduleActivityReaderProvider.overrideWithValue(reader),
    ]);
    addTearDown(container.dispose);

    await expectLater(
      container.read(
        ganttHostScheduleActivityPageProvider(('project-1', null)).future,
      ),
      throwsA(isA<GanttScheduleActivityContractException>()),
    );
  });

  test('accepts snapshot-consistent page with an opaque snapshot ID', () async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(
        items: [_activity('event-1')],
        nextCursor: 'cursor-2',
        consistency: GanttScheduleActivityConsistency.snapshotConsistent,
        snapshotId: 'snapshot:opaque-17',
      ),
    });
    final container = ProviderContainer(overrides: [
      ganttScheduleActivityReaderProvider.overrideWithValue(reader),
    ]);
    addTearDown(container.dispose);

    final page = await container.read(
      ganttHostScheduleActivityPageProvider(('project-1', null)).future,
    );
    expect(page.snapshotId, 'snapshot:opaque-17');
    expect(page.consistency, GanttScheduleActivityConsistency.snapshotConsistent);
  });

  testWidgets('rejects a page from a different snapshot', (tester) async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(
        items: [_activity('new')],
        nextCursor: 'cursor-2',
        consistency: GanttScheduleActivityConsistency.snapshotConsistent,
        snapshotId: 'snapshot-A',
      ),
      'cursor-2': GanttScheduleActivityPage(
        items: [_activity('old', minute: 1)],
        consistency: GanttScheduleActivityConsistency.snapshotConsistent,
        snapshotId: 'snapshot-B',
      ),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(reader),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(projectId: 'project-1'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Load older activity'));
    await tester.pumpAndSettle();

    expect(find.text('Activity new'), findsOneWidget);
    expect(find.text('Activity old'), findsNothing);
    expect(find.text('Could not load older activity'), findsOneWidget);
  });

  testWidgets('authorization changes stop cursor retry and offer feed refresh',
      (tester) async {
    final reader = _PagedReader({
      null: _page(['new'], next: 'cursor-2'),
      'cursor-2': const GanttScheduleActivityAccessDeniedException(),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(reader),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(projectId: 'project-1'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Load older activity'));
    await tester.pumpAndSettle();

    expect(find.text('Activity new'), findsOneWidget);
    expect(find.text('Access to this activity feed has changed.'), findsOneWidget);
    expect(find.text('Refresh activity feed'), findsOneWidget);
    expect(find.text('Retry loading older activity'), findsNothing);
    expect(find.text('Load older activity'), findsNothing);
  });

  testWidgets('expired cursor prompts refresh instead of retrying same cursor',
      (tester) async {
    final reader = _PagedReader({
      null: _page(['new'], next: 'cursor-2'),
      'cursor-2': const GanttScheduleActivityCursorExpiredException(),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(reader),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(projectId: 'project-1'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Load older activity'));
    await tester.pumpAndSettle();

    expect(find.text('This activity page has expired.'), findsOneWidget);
    expect(find.text('Refresh activity feed'), findsOneWidget);
    expect(find.text('Retry loading older activity'), findsNothing);
    expect(find.text('Load older activity'), findsNothing);
  });

  test('page reader receives the opaque cursor and project scope unchanged', () async {
    final reader = _PagedReader({
      null: _page(['new', 'middle'], next: 'opaque/cursor-2'),
      'opaque/cursor-2': _page(['old']),
    });
    final container = ProviderContainer(overrides: [
      ganttScheduleActivityReaderProvider.overrideWithValue(reader),
    ]);
    addTearDown(container.dispose);

    final first = await container.read(
      ganttHostScheduleActivityPageProvider(('project-1', null)).future,
    );
    final second = await container.read(
      ganttHostScheduleActivityPageProvider(
        ('project-1', first.nextCursor),
      ).future,
    );

    expect(reader.requests, [
      ('project-1', null, 20),
      ('project-1', 'opaque/cursor-2', 20),
    ]);
    expect(second.items.single.eventId, 'old');
  });

  test('rejects an empty page that advertises another cursor', () async {
    final reader = _PagedReader({
      null: GanttScheduleActivityPage(items: [], nextCursor: 'cursor-2'),
    });
    final container = ProviderContainer(overrides: [
      ganttScheduleActivityReaderProvider.overrideWithValue(reader),
    ]);
    addTearDown(container.dispose);

    await expectLater(
      container.read(
        ganttHostScheduleActivityPageProvider(('project-1', null)).future,
      ),
      throwsA(isA<GanttScheduleActivityContractException>()),
    );
  });

  test('legacy reader remains a valid single page and cannot be paged', () async {
    final reader = _LegacyReader();
    final container = ProviderContainer(overrides: [
      ganttScheduleActivityReaderProvider.overrideWithValue(reader),
    ]);
    addTearDown(container.dispose);

    final page = await container.read(
      ganttHostScheduleActivityPageProvider(('project-legacy', null)).future,
    );
    expect(page.items.single.eventId, 'legacy');
    expect(page.hasMore, isFalse);

    await expectLater(
      container.read(
        ganttHostScheduleActivityPageProvider(('project-legacy', 'not-supported')).future,
      ),
      throwsA(isA<GanttScheduleActivityPaginationUnavailableException>()),
    );
  });

  testWidgets('panel appends older events and keeps the first page visible',
      (tester) async {
    final reader = _PagedReader({
      null: _page(['new', 'middle'], next: 'cursor-2'),
      'cursor-2': _page(['old']),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(reader),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(projectId: 'project-1'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Activity new'), findsOneWidget);
    expect(find.text('Activity middle'), findsOneWidget);
    await tester.tap(find.text('Load older activity'));
    await tester.pumpAndSettle();

    expect(find.text('Activity new'), findsOneWidget);
    expect(find.text('Activity middle'), findsOneWidget);
    expect(find.text('Activity old'), findsOneWidget);
    expect(find.text('Load older activity'), findsNothing);
  });

  testWidgets('rejects duplicate identities across page boundaries', (tester) async {
    final reader = _PagedReader({
      null: _page(['new'], next: 'cursor-2'),
      'cursor-2': _page(['new']),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(reader),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(projectId: 'project-1'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Load older activity'));
    await tester.pumpAndSettle();

    expect(find.text('Activity new'), findsOneWidget);
    expect(find.text('Could not load older activity'), findsOneWidget);
  });

  testWidgets('rejects a page that breaks newest-first ordering across pages',
      (tester) async {
    final reader = _PagedReader({
      null: _page(['middle'], next: 'cursor-2'),
      'cursor-2': _page(['new']),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(reader),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(projectId: 'project-1'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Load older activity'));
    await tester.pumpAndSettle();

    expect(find.text('Activity middle'), findsOneWidget);
    expect(find.text('Activity new'), findsNothing);
    expect(find.text('Could not load older activity'), findsOneWidget);
  });

  testWidgets('failed older page preserves feed and can be retried',
      (tester) async {
    final reader = _PagedReader({
      null: _page(['new'], next: 'cursor-2'),
      'cursor-2': StateError('temporary failure'),
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(reader),
      ],
      child: const MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(projectId: 'project-1'),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Load older activity'));
    await tester.pumpAndSettle();
    expect(find.text('Activity new'), findsOneWidget);
    expect(find.text('Could not load older activity'), findsOneWidget);

    reader.pages['cursor-2'] = _page(['old']);
    await tester.tap(find.text('Retry loading older activity'));
    await tester.pumpAndSettle();

    expect(find.text('Activity new'), findsOneWidget);
    expect(find.text('Activity old'), findsOneWidget);
  });
}

GanttScheduleActivity _activityAt(String id) => GanttScheduleActivity(
  eventId: id,
  kind: GanttScheduleActivityKind.taskUpdated,
  summary: 'Activity $id',
  occurredAt: DateTime.utc(2026, 12, 15, 12),
);

GanttScheduleActivity _activity(String id, {int minute = 0}) =>
    GanttScheduleActivity(
      eventId: id,
      kind: GanttScheduleActivityKind.taskUpdated,
      summary: 'Activity $id',
      occurredAt: DateTime.utc(2026, 12, 15, 12).subtract(
        Duration(minutes: minute),
      ),
    );

GanttScheduleActivityPage _page(List<String> ids, {String? next}) =>
    GanttScheduleActivityPage(
      items: [
        for (var i = 0; i < ids.length; i++)
          GanttScheduleActivity(
            eventId: ids[i],
            kind: GanttScheduleActivityKind.taskUpdated,
            summary: 'Activity ${ids[i]}',
            occurredAt: DateTime.utc(2026, 12, 15, 12).subtract(
              Duration(minutes: _eventMinute(ids[i])),
            ),
          ),
      ],
      nextCursor: next,
    );

int _eventMinute(String id) => switch (id) {
  'new' => 0,
  'middle' => 1,
  'old' => 2,
  _ => 3,
};

class _PagedReader extends _LegacyReader
    implements GanttScheduleActivityPageReader {
  _PagedReader(this.pages);

  final Map<String?, Object> pages;
  final requests = <(String, String?, int)>[];

  @override
  Future<GanttScheduleActivityPage> readActivityPage({
    required String projectId,
    String? cursor,
    int limit = 20,
  }) async {
    requests.add((projectId, cursor, limit));
    final result = pages[cursor];
    if (result is GanttScheduleActivityPage) return result;
    throw result!;
  }
}

class _LegacyReader implements GanttScheduleActivityReader {
  @override
  Future<List<GanttScheduleActivity>> readActivities({
    String? projectId,
    String? taskId,
    int limit = 20,
  }) async => [
    GanttScheduleActivity(
      eventId: 'legacy',
      kind: GanttScheduleActivityKind.taskCreated,
      summary: 'Legacy event',
      occurredAt: DateTime.utc(2026, 12, 15),
    ),
  ];
}
