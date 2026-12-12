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

final class _ForeignCommandNavigationPlugin implements AlhambraPlugin {
  static const pluginId = 'example.foreign-navigation';

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Foreign navigation plugin',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.navigation.registerGroup(
      const NavigationGroup(
        id: 'example.foreign-navigation.group',
        title: 'FOREIGN',
      ),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'example.foreign-navigation.destination',
        ownerId: pluginId,
        groupId: 'example.foreign-navigation.group',
        label: 'Foreign command',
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

    test('route aliases migrate one old identity without chaining', () {
      final aliases = PluginNavigationRouteAliases([
        const PluginNavigationRouteAlias(
          context: NavigationContext.home,
          oldPluginId: 'legacy.greeting',
          oldContributionId: 'legacy.greeting.start',
          newPluginId: 'example.greeting',
          newContributionId: 'example.greeting.navigation',
        ),
      ]);
      final oldLocation = PluginNavigationLocation(
        context: NavigationContext.home,
        pluginId: 'legacy.greeting',
        contributionId: 'legacy.greeting.start',
        queryParameters: const {'tab': 'recent'},
      );

      final migrated = aliases.resolve(oldLocation);
      expect(migrated.pluginId, 'example.greeting');
      expect(migrated.contributionId, 'example.greeting.navigation');
      expect(migrated.queryParameters, {'tab': 'recent'});
      expect(
        aliases.resolve(migrated),
        migrated,
        reason: 'Aliases are one-step and never chain.',
      );
    });

    test('route aliases reject duplicate sources and unbounded configuration',
        () {
      const alias = PluginNavigationRouteAlias(
        context: NavigationContext.home,
        oldPluginId: 'legacy.plugin',
        oldContributionId: 'legacy.destination',
        newPluginId: 'current.plugin',
        newContributionId: 'current.destination',
      );
      expect(
        () => PluginNavigationRouteAliases([alias, alias]),
        throwsArgumentError,
      );
      expect(
        () => PluginNavigationRouteAliases(
          List.generate(129, (index) => PluginNavigationRouteAlias(
            context: NavigationContext.home,
            oldPluginId: 'legacy.plugin.$index',
            oldContributionId: 'legacy.destination.$index',
            newPluginId: 'current.plugin.$index',
            newContributionId: 'current.destination.$index',
          )),
        ),
        throwsArgumentError,
      );
    });

    test('Flutter Router parser restores and parses canonical locations',
        () async {
      final parser = PluginNavigationRouteInformationParser();
      final configuration = await parser.parseRouteInformation(
        RouteInformation(
          uri: Uri.parse(
            '/home/plugins/plugin.example/plugin.example.orders?tab=open',
          ),
        ),
      );
      expect(configuration.context, NavigationContext.home);
      expect(
        parser.restoreRouteInformation(configuration)?.uri.toString(),
        '/home/plugins/plugin.example/plugin.example.orders?tab=open',
      );
    });

    test('rejects unsupported, malformed and unbounded routes', () {
      final oversizedValue = List.filled(513, 'x').join();
      expect(codec.tryParse(Uri.parse('/unknown/plugins/a/b')), isNull);
      expect(codec.tryParse(Uri.parse('/home/plugins/a')), isNull);
      expect(
        codec.tryParse(Uri.parse('https://example.com/home/plugins/a/b')),
        isNotNull,
      );
      expect(
        codec.tryParse(Uri.parse('//example.com/home/plugins/a/b')),
        isNull,
      );
      expect(
        codec.tryParse(Uri.parse('javascript:/home/plugins/a/b')),
        isNull,
      );
      expect(
        codec.tryParse(
          Uri.parse('https://user:secret@example.com/home/plugins/a/b'),
        ),
        isNull,
      );
      expect(codec.tryParse(Uri.parse('https:/home/plugins/a/b')), isNull);
      expect(codec.tryParse(Uri.parse('/workspaces//plugins/a/b')), isNull);
      expect(codec.tryParse(Uri.parse('/home/plugins/a/b?=invalid')), isNull);
      expect(
        codec.tryParse(
          Uri.parse('/home/plugins/a/b?tab=$oversizedValue'),
        ),
        isNull,
      );
      expect(
        () => codec.encode(
          const PluginNavigationLocation(
            context: NavigationContext.home,
            pluginId: 'plugin.example',
            contributionId: 'plugin.example.orders',
            queryParameters: {'': 'invalid'},
          ),
        ),
        throwsArgumentError,
      );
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

    test('migrates a retired route then validates the new live owner',
        () async {
      final manager = PluginManager();
      await manager.activate(GreetingPlugin());
      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
        routeAliases: PluginNavigationRouteAliases([
          const PluginNavigationRouteAlias(
            context: NavigationContext.home,
            oldPluginId: 'legacy.greeting',
            oldContributionId: 'legacy.greeting.start',
            newPluginId: 'example.greeting',
            newContributionId: 'example.greeting.navigation',
          ),
        ]),
      );
      addTearDown(controller.dispose);

      expect(
        controller.restoreLocation(
          Uri.parse(
            '/home/plugins/legacy.greeting/legacy.greeting.start?tab=recent',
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
          Uri.parse(
            '/home/plugins/legacy.greeting/legacy.greeting.start',
          ),
        ),
        isTrue,
        reason: 'The alias is not proof of ownership; the live target is.',
      );

      final forgedAliasController = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
        routeAliases: PluginNavigationRouteAliases([
          const PluginNavigationRouteAlias(
            context: NavigationContext.home,
            oldPluginId: 'legacy.greeting',
            oldContributionId: 'legacy.greeting.start',
            newPluginId: 'another.plugin',
            newContributionId: 'example.greeting.navigation',
          ),
        ]),
      );
      addTearDown(forgedAliasController.dispose);
      expect(
        forgedAliasController.restoreLocation(
          Uri.parse(
            '/home/plugins/legacy.greeting/legacy.greeting.start',
          ),
        ),
        isFalse,
        reason: 'A host alias cannot spoof the live contribution owner.',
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

    testWidgets('dispatches only commands owned by the navigation plugin',
        (tester) async {
      _CommandPlugin.executions = 0;
      final manager = PluginManager();
      await manager.activate(_CommandPlugin());

      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              hostContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
        buildContext: () => hostContext,
      );
      addTearDown(controller.dispose);

      expect(
        controller.restoreLocation(
          Uri.parse(
            '/home/plugins/example.command/example.command.destination',
          ),
        ),
        isTrue,
      );
      expect(_CommandPlugin.executions, 0);

      await controller.navigateTo(controller.sections.single.items.single);
      expect(_CommandPlugin.executions, 1);
      expect(controller.selectedContributionId, 'example.command.destination');
    });

    testWidgets('rejects a command owned by a different plugin',
        (tester) async {
      _CommandPlugin.executions = 0;
      final manager = PluginManager();
      await manager.activate(_CommandPlugin());
      await manager.activate(_ForeignCommandNavigationPlugin());

      late BuildContext hostContext;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              hostContext = context;
              return const SizedBox.shrink();
            },
          ),
        ),
      );

      final controller = PluginNavigationController(
        runtime: manager.runtime,
        context: NavigationContext.home,
        buildContext: () => hostContext,
      );
      addTearDown(controller.dispose);

      final foreignItem = controller.sections
          .expand((section) => section.items)
          .singleWhere(
            (item) => item.id == 'example.foreign-navigation.destination',
          );
      await expectLater(
        controller.navigateTo(foreignItem),
        throwsStateError,
      );
      expect(_CommandPlugin.executions, 0);
    });
  });
}
