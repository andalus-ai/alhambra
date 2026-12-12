import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/greeting_plugin.dart';
import '../lib/plugin_navigation_controller.dart';

void main() {
  group('PluginNavigationController', () {
    testWidgets('projects contributions and resolves views at selection time',
        (tester) async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
      );
      addTearDown(controller.dispose);

      expect(controller.sections, hasLength(1));
      expect(
        controller.sections.single.items.single.id,
        'example.greeting.navigation',
      );
      expect(
        controller.selectedContributionId,
        'example.greeting.navigation',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(builder: controller.buildSelectedView),
        ),
      );
      expect(find.text('Hello from an Alhambra plugin.'), findsOneWidget);

      final staleItem = controller.sections.single.items.single;
      await manager.deactivate(GreetingPlugin.pluginId);
      expect(controller.sections, isEmpty);
      expect(controller.selectedContributionId, isNull);

      await controller.navigateTo(staleItem);
      await tester.pump();
      expect(find.text('Select a plugin destination.'), findsOneWidget);
    });

    test('filters contributions by the active shell context', () async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final home = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
      );
      final admin = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.admin,
      );
      final workspace = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.workspace,
      );
      addTearDown(home.dispose);
      addTearDown(admin.dispose);
      addTearDown(workspace.dispose);

      expect(home.sections.single.items.single.label, 'Welcome');
      expect(admin.sections.single.items.single.label, 'Welcome');
      expect(workspace.sections, isEmpty);
    });

    testWidgets('reports a missing view instead of invoking a stale builder',
        (tester) async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
      );
      addTearDown(controller.dispose);

      manager.runtime.views.unregister('example.greeting.welcome');
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(builder: controller.buildSelectedView),
        ),
      );
      expect(
        find.text('The contributed view is unavailable.'),
        findsOneWidget,
      );
    });
  });
}
