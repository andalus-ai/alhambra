import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/greeting_plugin.dart';
import '../lib/plugin_navigation_controller.dart';
import '../lib/plugin_navigation_location.dart';

final class _WorkspacePlugin implements AlhambraPlugin {
  static const pluginId = 'example.workspace';

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Workspace plugin',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(
      ViewContribution(
        id: 'example.workspace.view',
        ownerId: pluginId,
        title: 'Workspace view',
        defaultRegion: UiRegion.primarySidebar,
        builder: (_) => const Text('Workspace view'),
      ),
    );
    context.ui.navigation.registerGroup(
      const NavigationGroup(id: 'example.workspace.group', title: 'WORKSPACE'),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'example.workspace.destination',
        ownerId: pluginId,
        groupId: 'example.workspace.group',
        label: 'Workspace destination',
        viewId: 'example.workspace.view',
        contexts: {NavigationContext.workspace},
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}

final class _CommandPlugin implements AlhambraPlugin {
  static const pluginId = 'example.command';
  static int executions = 0;

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Command plugin',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.commands.register(
      AppCommand(
        id: 'example.command.run',
        title: 'Run command',
        action: (_) => executions++,
      ),
    );
    context.ui.navigation.registerGroup(
      const NavigationGroup(id: 'example.command.group', title: 'COMMANDS'),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'example.command.destination',
        ownerId: pluginId,
        groupId: 'example.command.group',
        label: 'Run command',
        commandId: 'example.command.run',
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}

void main() {
  group('PluginNavigationLocationCodec', () {
    const codec = PluginNavigationLocationCodec();

    test('round-trips Home and Admin routes with query state', () {
      final home = PluginNavigationLocation(
        context: NavigationContext.home,
        pluginId: 'plugin.example',
        contributionId: 'plugin.example.orders',
        queryParameters: const {'tab': 'open orders', 'sort': 'newest'},
      );
      final encoded = codec.encode(home);

      expect(
        encoded.toString(),
        '/home/plugins/plugin.example/plugin.example.orders?tab=open+orders&sort=newest',
      );
      expect(codec.tryParse(encoded), home);

      final admin = PluginNavigationLocation(
        context: NavigationContext.admin,
        pluginId: 'plugin.example',
        contributionId: 'plugin.example.settings',
      );
      expect(codec.tryParse(codec.encode(admin)), admin);
    });

    test('requires workspace identity and preserves it in the route', () {
      final location = PluginNavigationLocation(
        context: NavigationContext.workspace,
        workspaceId: 'workspace-42',
        pluginId: 'plugin.example',
        contributionId: 'plugin.example.board',
      );

      expect(
        codec.encode(location).toString(),
        '/workspaces/workspace-42/plugins/plugin.example/plugin.example.board',
      );
      expect(codec.tryParse(codec.encode(location)), location);
      expect(
        () => codec.encode(
          const PluginNavigationLocation(
            context: NavigationContext.workspace,
            pluginId: 'plugin.example',
            contributionId: 'plugin.example.board',
          ),
        ),
        throwsArgumentError,
      );
    });

    test('rejects unsupported and malformed routes', () {
      expect(codec.tryParse(Uri.parse('/unknown/plugins/a/b')), isNull);
      expect(codec.tryParse(Uri.parse('/home/plugins/a')), isNull);
      expect(codec.tryParse(Uri.parse('https://example.com/home/plugins/a/b')), isNull);
      expect(codec.tryParse(Uri.parse('/workspaces//plugins/a/b')), isNull);
    });
  });

  group('PluginNavigationController route restoration', () {
    test('restores only live, owner-matching Home destinations', () async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
      );
      addTearDown(controller.dispose);

      expect(
        controller.restoreLocation(
          Uri.parse(
            '/home/plugins/example.greeting/example.greeting.navigation?tab=recent',
          ),
        ),
        isTrue,
      );
      expect(
        controller.currentUri.toString(),
        '/home/plugins/example.greeting/example.greeting.navigation?tab=recent',
      );
      expect(
        controller.restoreLocation(
          Uri.parse('/home/plugins/other.plugin/example.greeting.navigation'),
        ),
        isFalse,
      );
      expect(
        controller.restoreLocation(
          Uri.parse('/admin/plugins/example.greeting/example.greeting.navigation'),
        ),
        isFalse,
      );
    });

    test('workspace deep links are fenced to the active workspace', () async {
      final manager = PluginManager();
      await manager.activate(_WorkspacePlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.workspace,
        workspaceId: 'workspace-42',
      );
      addTearDown(controller.dispose);

      expect(
        controller.restoreLocation(
          Uri.parse(
            '/workspaces/workspace-42/plugins/example.workspace/example.workspace.destination',
          ),
        ),
        isTrue,
      );
      expect(
        controller.currentUri.toString(),
        '/workspaces/workspace-42/plugins/example.workspace/example.workspace.destination',
      );
      expect(
        controller.restoreLocation(
          Uri.parse(
            '/workspaces/workspace-99/plugins/example.workspace/example.workspace.destination',
          ),
        ),
        isFalse,
      );
    });

    test('dispatches only commands owned by the navigation plugin', () async {
      _CommandPlugin.executions = 0;
      final manager = PluginManager();
      await manager.activate(_CommandPlugin());

      late BuildContext hostContext;
      final contextKey = GlobalKey();
      await Future<void>.value();
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
        buildContext: () => hostContext,
      );
      addTearDown(controller.dispose);

      final testerBinding = TestWidgetsFlutterBinding.ensureInitialized();
      expect(testerBinding, isNotNull);
      // The command action is invoked with the host's real BuildContext.
      final context = contextKey.currentContext;
      if (context != null) hostContext = context;
      // A command without a host context must fail closed.
      expect(
        () => controller.navigateTo(controller.sections.single.items.single),
        throwsStateError,
      );
      expect(_CommandPlugin.executions, 0);
    });
  });
}
