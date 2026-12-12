import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/greeting_plugin.dart';

void main() {
  testWidgets('one activated plugin view renders in Home and Admin shells', (
    tester,
  ) async {
    final manager = PluginManager();
    await manager.activate(GreetingPlugin());

    Widget feature(BuildContext context) {
      final region = manager.runtime.shellRegionResolver.resolve(
        ShellRegions.primarySidebar,
      );
      final contribution = region.contributions.single;
      final view = manager.runtime.views.get(contribution.targetViewId!);
      return view!.builder(context);
    }

    await tester.pumpWidget(
      MaterialApp(
        home: HomeShell(
          config: HomeShellConfig(
            shell: const ShellConfig(title: 'Home'),
            primaryContent: Builder(builder: feature),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hello from an Alhambra plugin.'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: AdminShell(
          config: AdminShellConfig(
            shell: const ShellConfig(title: 'Admin'),
            overview: Builder(builder: feature),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hello from an Alhambra plugin.'), findsOneWidget);

    await manager.deactivate(GreetingPlugin.pluginId);
    expect(manager.runtime.shellRegionRegistry.allContributions, isEmpty);
  });
}
