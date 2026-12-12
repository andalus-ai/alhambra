import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';
import 'package:ky_gantt/gantt/services/gantt_task_inspector_action_service.dart';

void main() {
  test('inspector action service keeps edits disabled by default', () {
    final actions = const GanttTaskInspectorActionService().actionsFor(
      onClearSelection: () {},
      onFocusBranch: () {},
      onTaskSelected: (_) {},
    );

    expect(actions.onTaskKindChanged, isNull);
    expect(actions.onStartDateChanged, isNull);
    expect(actions.onEndDateChanged, isNull);
    expect(actions.onMilestoneDateChanged, isNull);
    expect(actions.onDependencyChanged, isNull);
    expect(actions.onProgressChanged, isNull);
  });

  test('inspector action service forwards host-gated edit callbacks', () {
    var progress = -1.0;
    GanttTaskKind? kind;
    final date = DateTime(2026, 12, 12);
    DateTime? selectedDate;
    final actions = const GanttTaskInspectorActionService().actionsFor(
      onClearSelection: () {},
      onFocusBranch: () {},
      onTaskSelected: (_) {},
      onTaskKindChanged: (value) => kind = value,
      onStartDateChanged: (value) => selectedDate = value,
      onEndDateChanged: (value) => selectedDate = value,
      onMilestoneDateChanged: (value) => selectedDate = value,
      onDependencyChanged: (_) {},
      onProgressChanged: (value) => progress = value,
    );

    actions.onTaskKindChanged!(GanttTaskKind.milestone);
    actions.onStartDateChanged!(date);
    actions.onProgressChanged!(0.75);

    expect(kind, GanttTaskKind.milestone);
    expect(selectedDate, date);
    expect(progress, 0.75);
    expect(actions.onDependencyChanged, isNotNull);
    expect(actions.onEndDateChanged, isNotNull);
    expect(actions.onMilestoneDateChanged, isNotNull);
  });
}
