import 'package:flutter_test/flutter_test.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';

final class _NavigationPlugin implements AlhambraPlugin {
  static const pluginId = 'test.navigation';

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Navigation plugin',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.navigation.registerGroup(
      const NavigationGroup(id: 'test.group', title: 'TEST', order: 10),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'test.navigation.home',
        ownerId: pluginId,
        groupId: 'test.group',
        label: 'Home',
        order: 10,
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}

void main() {
  group('NavigationRegistry lifecycle', () {
    test('notifies listeners and removes groups and items on deactivation',
        () async {
      final manager = PluginManager();
      final registry = manager.runtime.navigation;
      var notifications = 0;
      registry.addListener(() => notifications++);

      await manager.activate(_NavigationPlugin());

      expect(registry.getGroup('test.group'), isNotNull);
      expect(registry.itemsForGroup('test.group'), hasLength(1));
      expect(notifications, greaterThan(0));
      final activatedRevision = registry.revision;

      await manager.deactivate(_NavigationPlugin.pluginId);

      expect(registry.getGroup('test.group'), isNull);
      expect(registry.itemsForGroup('test.group'), isEmpty);
      expect(registry.revision, greaterThan(activatedRevision));
      expect(notifications, greaterThan(1));
    });


    test('filters navigation groups and items by shell context', () {
      final registry = NavigationRegistry();
      registry.registerGroup(
        const NavigationGroup(id: 'shared.group', title: 'SHARED'),
        ownerId: 'plugin.shared',
      );
      registry.register(
        const NavigationContribution(
          id: 'shared.home',
          ownerId: 'plugin.shared',
          groupId: 'shared.group',
          label: 'Home entry',
          contexts: {NavigationContext.home},
        ),
      );
      registry.register(
        const NavigationContribution(
          id: 'shared.admin',
          ownerId: 'plugin.shared',
          groupId: 'shared.group',
          label: 'Admin entry',
          contexts: {NavigationContext.admin},
        ),
      );

      expect(
        registry.itemsForGroup(
          'shared.group',
          context: NavigationContext.home,
        ).map((item) => item.id),
        ['shared.home'],
      );
      expect(
        registry.itemsForGroup(
          'shared.group',
          context: NavigationContext.admin,
        ).map((item) => item.id),
        ['shared.admin'],
      );
      expect(
        registry.groupsForContext(NavigationContext.workspace),
        isEmpty,
      );
    });

    test('rejects cross-plugin takeover of a navigation group', () {
      final registry = NavigationRegistry();
      registry.registerGroup(
        const NavigationGroup(id: 'shared.group', title: 'Shared'),
        ownerId: 'plugin.one',
      );

      expect(
        () => registry.registerGroup(
          const NavigationGroup(id: 'shared.group', title: 'Hijacked'),
          ownerId: 'plugin.two',
        ),
        throwsA(isA<StateError>()),
      );
      expect(registry.getGroup('shared.group')?.title, 'Shared');
    });

    test('rejects cross-plugin takeover of a navigation item', () {
      final registry = NavigationRegistry();
      registry.register(
        const NavigationContribution(
          id: 'shared.item',
          ownerId: 'plugin.one',
          groupId: 'shared.group',
          label: 'Original',
        ),
      );

      expect(
        () => registry.register(
          const NavigationContribution(
            id: 'shared.item',
            ownerId: 'plugin.two',
            groupId: 'shared.group',
            label: 'Replacement',
          ),
        ),
        throwsA(isA<StateError>()),
      );
      expect(registry.get('shared.item')?.label, 'Original');
    });

    test('owner cleanup is idempotent', () {
      final registry = NavigationRegistry();
      registry.registerGroup(
        const NavigationGroup(id: 'owned.group', title: 'Owned'),
        ownerId: 'plugin.owner',
      );
      registry.register(
        const NavigationContribution(
          id: 'owned.item',
          ownerId: 'plugin.owner',
          groupId: 'owned.group',
          label: 'Owned item',
        ),
      );

      registry.unregisterAllForOwner('plugin.owner');
      final revision = registry.revision;
      registry.unregisterAllForOwner('plugin.owner');

      expect(registry.groups, isEmpty);
      expect(registry.all, isEmpty);
      expect(registry.revision, revision);
    });
  });
}
