import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';

import 'package:ky_gantt/gantt/widgets/gantt_schedule_activity_panel.dart';

void main() {
  testWidgets('shows explicit missing-reader state and retry', (tester) async {
    await tester.pumpWidget(const ProviderScope(
      child: MaterialApp(
        home: Scaffold(body: GanttScheduleActivityPanel(projectId: 'p-1')),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Schedule activity is not configured by the host'),
        findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
  });

  testWidgets('renders host activity with stable event identity and task selection',
      (tester) async {
    final reader = _ActivityReader([
      GanttScheduleActivity(
        eventId: 'evt-42',
        kind: GanttScheduleActivityKind.progressChanged,
        summary: 'Progress changed to 60%',
        occurredAt: DateTime.utc(2026, 12, 15, 8),
        taskId: 'task-7',
        taskTitle: 'Build foundation',
        actorLabel: 'Project lead',
      ),
    ]);
    String? selectedTaskId;
    await tester.pumpWidget(ProviderScope(
      overrides: [ganttScheduleActivityReaderProvider.overrideWithValue(reader)],
      child: MaterialApp(
        home: Scaffold(
          body: GanttScheduleActivityPanel(
            projectId: 'project-1',
            onTaskSelected: (id) => selectedTaskId = id,
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();

    expect(reader.projectId, 'project-1');
    expect(find.text('Progress changed to 60%'), findsOneWidget);
    expect(find.byKey(const ValueKey('gantt-activity-evt-42')), findsOneWidget);
    await tester.tap(find.text('Progress changed to 60%'));
    expect(selectedTaskId, 'task-7');
  });

  testWidgets('shows a real empty state for an empty host feed', (tester) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        ganttScheduleActivityReaderProvider.overrideWithValue(_ActivityReader([])),
      ],
      child: const MaterialApp(
        home: Scaffold(body: GanttScheduleActivityPanel(projectId: 'p-empty')),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('No schedule activity yet'), findsOneWidget);
  });
}

class _ActivityReader implements GanttScheduleActivityReader {
  _ActivityReader(this.items);

  final List<GanttScheduleActivity> items;
  String? projectId;

  @override
  Future<List<GanttScheduleActivity>> readActivities({
    String? projectId,
    String? taskId,
    int limit = 20,
  }) async {
    this.projectId = projectId;
    return items;
  }
}
