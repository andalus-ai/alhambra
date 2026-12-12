import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';

void main() {
  test('host project and navigation defaults do not assume application routes', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(ganttProjectSummariesProvider), isEmpty);
    expect(container.read(ganttHostNavigationProvider).openDashboard, isNull);
    expect(container.read(ganttHostNavigationProvider).openChart, isNull);
    expect(container.read(ganttHostNavigationProvider).openProject, isNull);
    expect(container.read(ganttScheduleReaderProvider), isNull);
    expect(container.read(ganttScheduleEditorProvider), isNull);
  });

  test('date range change carries revision and idempotency metadata', () {
    final change = GanttScheduleDateRangeChange(
      taskId: 'task-1',
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2026, 12, 5),
      expectedRevision: 'revision-7',
      idempotencyKey: 'edit-123',
    );

    expect(change.taskId, 'task-1');
    expect(change.expectedRevision, 'revision-7');
    expect(change.idempotencyKey, 'edit-123');
  });
}
