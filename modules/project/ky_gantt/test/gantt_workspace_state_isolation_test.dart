import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../lib/gantt/states/gantt_workspace_state.dart';
import '../lib/gantt/states/gantt_legacy_task_state_adapter.dart';

void main() {
  test('workspace presentation state has safe ephemeral defaults', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(selectedTaskProvider), isNull);
    expect(container.read(searchQueryProvider), isEmpty);
    expect(container.read(zoomLevelProvider), 1);
    expect(container.read(viewModeProvider), ViewMode.week);

    final range = container.read(dateRangeProvider);
    expect(range.start.isBefore(range.end), isTrue);
  });

  test('legacy task adapter remains empty and isolated by default', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(operationalGanttTasksProvider), isEmpty);
    expect(container.read(ganttVisibleBranchTaskIdsProvider), isEmpty);
    expect(container.read(ganttTaskTitlesByIdProvider), isEmpty);
    expect(container.read(selectedOperationalGanttTaskProvider), isNull);
  });
}
