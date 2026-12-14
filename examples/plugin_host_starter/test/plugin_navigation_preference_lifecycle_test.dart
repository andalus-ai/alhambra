import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/plugin_navigation_controller.dart';
import '../lib/plugin_navigation_preference_lifecycle.dart';
import '../lib/plugin_navigation_preference_store.dart';

final class _NavigationPlugin implements AlhambraPlugin {
  static const pluginId = 'test.navigation.lifecycle';

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Navigation lifecycle',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(
      ViewContribution(
        id: 'test.navigation.lifecycle.view',
        ownerId: pluginId,
        title: 'Destination',
        defaultRegion: UiRegion.primarySidebar,
        builder: (_) => const Text('Destination'),
      ),
    );
    context.ui.navigation.registerGroup(
      const NavigationGroup(
        id: 'test.navigation.lifecycle.group',
        title: 'Test',
      ),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'test.navigation.lifecycle.destination',
        ownerId: pluginId,
        groupId: 'test.navigation.lifecycle.group',
        label: 'Destination',
        viewId: 'test.navigation.lifecycle.view',
        contexts: {NavigationContext.home},
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}

final class _Store implements PluginNavigationPreferenceStore {
  final Map<String, String> values = {};

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async {
    values[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    values.remove(key);
  }
}

final class _FailingStore implements PluginNavigationPreferenceStore {
  @override
  Future<String?> read(String key) async => throw StateError('read failed');

  @override
  Future<void> write(String key, String value) async =>
      throw StateError('write failed');

  @override
  Future<void> remove(String key) async =>
      throw StateError('remove failed');
}

void main() {
  test('lifecycle restores a valid route and persists later selections',
      () async {
    final manager = PluginManager();
    await manager.activate(_NavigationPlugin());
    final store = _Store();
    const key = 'alhambra.plugin-navigation.v1/home/global';
    const destination =
        '/home/plugins/test.navigation.lifecycle/test.navigation.lifecycle.destination';
    store.values[key] = destination;

    final controller = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.home,
    );
    final lifecycle = PluginNavigationPreferenceLifecycle(
      controller: controller,
      store: store,
    );
    addTearDown(controller.dispose);
    addTearDown(lifecycle.dispose);

    expect(await lifecycle.restore(), isTrue);
    expect(
      controller.selectedContributionId,
      'test.navigation.lifecycle.destination',
    );

    controller.restoreLocation(Uri.parse('$destination?tab=private'));
    await lifecycle.persist();

    expect(store.values[key], destination);
    expect(store.values[key], isNot(contains('private')));
  });

  test('storage failures are reported and do not escape lifecycle restore',
      () async {
    final manager = PluginManager();
    await manager.activate(_NavigationPlugin());
    final controller = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.home,
    );
    Object? reported;
    final lifecycle = PluginNavigationPreferenceLifecycle(
      controller: controller,
      store: _FailingStore(),
      onError: (error, _) => reported = error,
    );
    addTearDown(controller.dispose);
    addTearDown(lifecycle.dispose);

    expect(await lifecycle.restore(), isFalse);
    expect(reported, isA<StateError>());
  });

  test('controller changes schedule persistence without blocking navigation',
      () async {
    final manager = PluginManager();
    await manager.activate(_NavigationPlugin());
    final store = _Store();
    final controller = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.home,
    );
    final lifecycle = PluginNavigationPreferenceLifecycle(
      controller: controller,
      store: store,
    );
    addTearDown(controller.dispose);
    addTearDown(lifecycle.dispose);

    const destination =
        '/home/plugins/test.navigation.lifecycle/test.navigation.lifecycle.destination';
    expect(controller.restoreLocation(Uri.parse(destination)), isTrue);
    await lifecycle.persist();

    expect(
      store.values['alhambra.plugin-navigation.v1/home/global'],
      destination,
    );
  });
}
