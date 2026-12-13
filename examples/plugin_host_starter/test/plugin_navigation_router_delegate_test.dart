import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/greeting_plugin.dart';
import '../lib/plugin_navigation_controller.dart';
import '../lib/plugin_navigation_location.dart';
import '../lib/plugin_navigation_router_delegate.dart';

final class _WorkspaceRoutePlugin implements AlhambraPlugin {
  static const pluginId = 'test.workspace-route';

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Workspace route test',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(
      ViewContribution(
        id: 'test.workspace-route.view',
        ownerId: pluginId,
        title: 'Workspace route',
        defaultRegion: UiRegion.primarySidebar,
        builder: (_) => const Text('Workspace route view'),
      ),
    );
    context.ui.navigation.registerGroup(
      const NavigationGroup(
        id: 'test.workspace-route.group',
        title: 'Workspace',
      ),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'test.workspace-route.destination',
        ownerId: pluginId,
        groupId: 'test.workspace-route.group',
        label: 'Workspace route',
        viewId: 'test.workspace-route.view',
        contexts: {NavigationContext.workspace},
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}

void main() {
  group('PluginNavigationRouterDelegate', () {
    testWidgets('restores a live route and exposes it as router configuration',
        (tester) async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
      );
      final delegate = PluginNavigationRouterDelegate(
        controller: controller,
        buildShell: (_) => const Scaffold(body: Text('Host shell')),
        buildUnavailable: (_, location) =>
            Scaffold(body: Text('Unavailable: ${location.contributionId}')),
      );
      addTearDown(delegate.dispose);
      addTearDown(controller.dispose);

      final location = PluginNavigationLocation(
        context: NavigationContext.home,
        pluginId: GreetingPlugin.pluginId,
        contributionId: 'example.greeting.navigation',
      );
      await delegate.setNewRoutePath(location);

      expect(controller.selectedContributionId, location.contributionId);
      expect(delegate.currentConfiguration, location);

      await tester.pumpWidget(
        MaterialApp(home: Builder(builder: delegate.build)),
      );
      expect(find.text('Host shell'), findsOneWidget);
    });

    testWidgets('renders unavailable state for removed or unknown plugins',
        (tester) async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
      );
      final delegate = PluginNavigationRouterDelegate(
        controller: controller,
        buildShell: (_) => const Scaffold(body: Text('Host shell')),
        buildUnavailable: (_, location) =>
            Scaffold(body: Text('Unavailable: ${location.contributionId}')),
      );
      addTearDown(delegate.dispose);
      addTearDown(controller.dispose);

      final missing = PluginNavigationLocation(
        context: NavigationContext.home,
        pluginId: 'missing.plugin',
        contributionId: 'missing.plugin.destination',
      );
      await delegate.setNewRoutePath(missing);
      await tester.pumpWidget(
        MaterialApp(home: Builder(builder: delegate.build)),
      );

      expect(delegate.currentConfiguration, missing);
      expect(
        find.text('Unavailable: missing.plugin.destination'),
        findsOneWidget,
      );
      expect(controller.selectedContributionId, 'example.greeting.navigation');
    });

    testWidgets('shows unavailable route when the selected plugin is removed',
        (tester) async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
      );
      final delegate = PluginNavigationRouterDelegate(
        controller: controller,
        buildShell: (_) => const Scaffold(body: Text('Host shell')),
        buildUnavailable: (_, location) =>
            Scaffold(body: Text('Unavailable: ${location.contributionId}')),
      );
      addTearDown(delegate.dispose);
      addTearDown(controller.dispose);

      await tester.pumpWidget(
        MaterialApp(home: Builder(builder: delegate.build)),
      );
      await manager.deactivate(GreetingPlugin.pluginId);
      await tester.pump();

      expect(
        find.text('Unavailable: example.greeting.navigation'),
        findsOneWidget,
      );
    });

    test('controller selection changes update the router configuration',
        () async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
      );
      final delegate = PluginNavigationRouterDelegate(
        controller: controller,
        buildShell: (_) => const SizedBox.shrink(),
        buildUnavailable: (_, _) => const SizedBox.shrink(),
      );
      addTearDown(delegate.dispose);
      addTearDown(controller.dispose);

      final before = delegate.currentConfiguration;
      expect(before?.contributionId, 'example.greeting.navigation');

      // A rejected route remains visible as an unavailable location rather
      // than mutating the trusted host scope or selecting another plugin.
      final rejected = PluginNavigationLocation(
        context: NavigationContext.admin,
        pluginId: GreetingPlugin.pluginId,
        contributionId: 'example.greeting.navigation',
      );
      await delegate.setNewRoutePath(rejected);
      expect(delegate.currentConfiguration, rejected);
      expect(controller.selectedContributionId, 'example.greeting.navigation');
    });

    test('workspace switch replaces old route and browser history stays fenced',
        () async {
      final manager = PluginManager();
      await manager.activate(_WorkspaceRoutePlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.workspace,
        workspaceId: 'workspace-a',
      );
      final delegate = PluginNavigationRouterDelegate(
        controller: controller,
        buildShell: (_) => const SizedBox.shrink(),
        buildUnavailable: (_, location) =>
            Text('Unavailable: ${location.workspaceId}'),
      );
      addTearDown(delegate.dispose);
      addTearDown(controller.dispose);

      final routeA = PluginNavigationLocation(
        context: NavigationContext.workspace,
        workspaceId: 'workspace-a',
        pluginId: _WorkspaceRoutePlugin.pluginId,
        contributionId: 'test.workspace-route.destination',
      );
      final routeB = PluginNavigationLocation(
        context: NavigationContext.workspace,
        workspaceId: 'workspace-b',
        pluginId: _WorkspaceRoutePlugin.pluginId,
        contributionId: 'test.workspace-route.destination',
      );

      await delegate.setNewRoutePath(routeA);
      expect(delegate.currentConfiguration?.workspaceId, 'workspace-a');

      // The host has accepted a trusted workspace switch. The selected
      // destination is reconciled into B, never left pointing at A.
      controller.switchWorkspace('workspace-b');
      expect(controller.workspaceId, 'workspace-b');
      expect(delegate.currentConfiguration?.workspaceId, 'workspace-b');

      // Simulate browser back to A. The route remains unavailable and cannot
      // switch the trusted session back to workspace A.
      await delegate.setNewRoutePath(routeA);
      expect(delegate.currentConfiguration?.workspaceId, 'workspace-a');
      expect(controller.workspaceId, 'workspace-b');
      expect(controller.selectedContributionId,
          'test.workspace-route.destination');

      // A valid history entry for the current scope restores normally.
      await delegate.setNewRoutePath(routeB);
      expect(delegate.currentConfiguration?.workspaceId, 'workspace-b');
      expect(controller.workspaceId, 'workspace-b');
    });

    test('changing host context rebinds the delegate to the new controller',
        () async {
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
      final delegate = PluginNavigationRouterDelegate(
        controller: home,
        buildShell: (_) => const SizedBox.shrink(),
        buildUnavailable: (_, __) => const SizedBox.shrink(),
      );
      addTearDown(delegate.dispose);
      addTearDown(home.dispose);
      addTearDown(admin.dispose);

      delegate.updateController(admin);
      expect(delegate.currentConfiguration?.context, NavigationContext.admin);
    });
  });
}
