import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_gantt/ky_gantt.dart';

import '../lib/gantt_plugin.dart';

void main() {
  group('GanttPlugin host integration', () {
    late PluginManager manager;
    late GanttPlugin plugin;

    setUp(() {
      manager = PluginManager();
      plugin = GanttPlugin(
        scheduleReader: _ExampleScheduleReader(),
        projects: const [
          GanttProjectSummary(id: 'project-demo', name: 'Demo Project'),
        ],
      );
    });

    test('registers chart and dashboard contributions in the shared runtime',
        () async {
      await manager.activate(plugin);

      final views = manager.runtime.views.getAll();
      expect(
        views.map((view) => view.id),
        containsAll([
          GanttPlugin.chartViewId,
          GanttPlugin.dashboardViewId,
        ]),
      );
      expect(
        manager.runtime.navigation.groups.map((group) => group.id),
        contains(GanttPlugin.navigationGroupId),
      );
      expect(
        manager.runtime.navigation.getAll().map((item) => item.id),
        containsAll([
          'andalus.project.gantt.chart.navigation',
          'andalus.project.gantt.dashboard.navigation',
        ]),
      );

      await manager.deactivate(GanttPlugin.pluginId);

      expect(
        manager.runtime.views.getAll().map((view) => view.id),
        isNot(contains(GanttPlugin.chartViewId)),
      );
      expect(
        manager.runtime.navigation.getAll().map((item) => item.id),
        isNot(contains('andalus.project.gantt.chart.navigation')),
      );
      expect(
        manager.runtime.navigation.groups.map((group) => group.id),
        isNot(contains(GanttPlugin.navigationGroupId)),
      );
    });

    testWidgets('optional host activity reader is scoped into contributed views',
        (tester) async {
      final activityReader = _ExampleActivityReader();
      final activityPlugin = GanttPlugin(
        scheduleReader: _ExampleScheduleReader(),
        activityReader: activityReader,
        projects: const [
          GanttProjectSummary(id: 'project-demo', name: 'Demo Project'),
        ],
      );
      await manager.activate(activityPlugin);
      final view = manager.runtime.views
          .getAll()
          .singleWhere((item) => item.id == GanttPlugin.dashboardViewId);

      await tester.pumpWidget(
        MaterialApp(home: Builder(builder: view.builder)),
      );
      await tester.pumpAndSettle();

      final scope = ProviderScope.containerOf(
        tester.element(find.text('Gantt Dashboard')),
      );
      expect(
        scope.read(ganttScheduleActivityReaderProvider),
        same(activityReader),
      );
      expect(
        scope.read(ganttScheduleActivityPageReaderProvider),
        same(activityReader),
      );

      await manager.deactivate(GanttPlugin.pluginId);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('dashboard view receives host schedule and project providers',
        (tester) async {
      await manager.activate(plugin);
      final view = manager.runtime.views
          .getAll()
          .singleWhere((item) => item.id == GanttPlugin.dashboardViewId);

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(builder: view.builder),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Gantt Dashboard'), findsOneWidget);
      expect(find.text('Schedule Focus'), findsOneWidget);
      expect(find.text('Schedule data is unavailable'), findsNothing);
      final scope = ProviderScope.containerOf(
        tester.element(find.text('Gantt Dashboard')),
      );
      expect(scope.read(ganttScheduleActivityReaderProvider), isNull);

      await manager.deactivate(GanttPlugin.pluginId);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });
}

class _ExampleScheduleReader implements GanttScheduleReader {
  @override
  Future<List<GanttTask>> readTasks({String? projectId}) async {
    final tasks = [
      GanttTask(
        id: 'task-one',
        title: 'Requirements',
        startDate: DateTime(2026, 12, 1),
        endDate: DateTime(2026, 12, 3),
        projectId: 'project-demo',
        revision: 'r1',
      ),
      GanttTask(
        id: 'task-two',
        title: 'Implementation',
        startDate: DateTime(2026, 12, 4),
        endDate: DateTime(2026, 12, 10),
        projectId: 'project-demo',
        revision: 'r1',
        dependsOn: 'task-one',
        progress: 0.5,
      ),
    ];
    return tasks
        .where((task) => projectId == null || task.projectId == projectId)
        .toList(growable: false);
  }
}


class _ExampleActivityReader implements GanttScheduleActivityPageReader {
  @override
  Future<List<GanttScheduleActivity>> readActivities({
    String? projectId,
    String? taskId,
    int limit = 20,
  }) async => [
        GanttScheduleActivity(
          eventId: 'activity-1',
          kind: GanttScheduleActivityKind.taskUpdated,
          summary: 'Updated task',
          occurredAt: DateTime.utc(2026, 12, 16),
          taskId: 'task-one',
        ),
      ];

  @override
  Future<GanttScheduleActivityPage> readActivityPage({
    required String projectId,
    String? cursor,
    int limit = 20,
  }) async {
    if (projectId != 'project-demo') {
      throw StateError('Unexpected project scope: $projectId');
    }
    return GanttScheduleActivityPage(
      items: await readActivities(projectId: projectId, limit: limit),
    );
  }
}
