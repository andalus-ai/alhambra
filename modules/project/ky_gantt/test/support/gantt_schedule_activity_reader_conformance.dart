import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';

/// Runs the portable two-page contract checks against a host test adapter.
///
/// This fixture checks only the behavior visible through the Gantt port. Each
/// host must additionally test cursor authorization, expiry, tenant/principal
/// changes, snapshot retention, and concurrent writes against its own storage.
Future<void> expectGanttScheduleActivityReaderConformance({
  required GanttScheduleActivityPageReader reader,
  required String projectId,
  int pageSize = 20,
}) async {
  final first = await reader.readActivityPage(
    projectId: projectId,
    limit: pageSize,
  );
  _expectValidPage(first, pageSize: pageSize);
  if (!first.hasMore) return;

  final cursor = first.nextCursor!;
  expect(cursor.trim(), isNotEmpty, reason: 'next cursor must be opaque and non-blank');
  final second = await reader.readActivityPage(
    projectId: projectId,
    cursor: cursor,
    limit: pageSize,
  );
  _expectValidPage(second, pageSize: pageSize);

  expect(
    second.consistency,
    first.consistency,
    reason: 'consistency guarantee cannot change within one cursor chain',
  );
  if (first.consistency == GanttScheduleActivityConsistency.snapshotConsistent) {
    expect(first.snapshotId, isNotNull);
    expect(second.snapshotId, first.snapshotId,
        reason: 'snapshot-consistent pages must share one snapshot identity');
  } else {
    expect(first.snapshotId, isNull);
    expect(second.snapshotId, isNull);
  }

  final firstIds = first.items.map((event) => event.eventId).toSet();
  for (final event in second.items) {
    expect(firstIds, isNot(contains(event.eventId)),
        reason: 'event IDs must not repeat across pages');
  }
  if (first.items.isNotEmpty && second.items.isNotEmpty) {
    final previous = first.items.last;
    final current = second.items.first;
    final timestampOrder = current.occurredAt.compareTo(previous.occurredAt);
    expect(
      timestampOrder < 0 ||
          (timestampOrder == 0 &&
              current.eventId.compareTo(previous.eventId) <= 0),
      isTrue,
      reason: 'page boundary must follow occurredAt DESC, then eventId DESC',
    );
  }

  if (second.hasMore) {
    expect(second.nextCursor, isNot(cursor),
        reason: 'cursor must advance and must not cycle');
    expect(second.items, isNotEmpty,
        reason: 'a page with a continuation cursor cannot be empty');
  }
}

void _expectValidPage(
  GanttScheduleActivityPage page, {
  required int pageSize,
}) {
  expect(page.items.length, lessThanOrEqualTo(pageSize));
  final ids = <String>{};
  for (final event in page.items) {
    expect(event.eventId.trim(), isNotEmpty);
    expect(ids.add(event.eventId), isTrue,
        reason: 'event IDs must be unique within a page');
    expect(event.summary.trim(), isNotEmpty);
  }
  for (var i = 1; i < page.items.length; i++) {
    final previous = page.items[i - 1];
    final current = page.items[i];
    final timestampOrder = current.occurredAt.compareTo(previous.occurredAt);
    expect(
      timestampOrder < 0 ||
          (timestampOrder == 0 &&
              current.eventId.compareTo(previous.eventId) <= 0),
      isTrue,
      reason: 'events must be ordered by occurredAt DESC, then eventId DESC',
    );
  }
  if (page.consistency == GanttScheduleActivityConsistency.snapshotConsistent) {
    expect(page.snapshotId?.trim(), isNotNull);
    expect(page.snapshotId!.trim(), isNotEmpty);
  } else {
    expect(page.snapshotId, isNull);
  }
  if (page.hasMore) {
    expect(page.nextCursor!.trim(), isNotEmpty);
    expect(page.items, isNotEmpty);
  }
}
