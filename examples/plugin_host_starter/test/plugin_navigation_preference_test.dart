import 'dart:async';

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/plugin_navigation_controller.dart';
import '../lib/plugin_navigation_preference_store.dart';

final class _WorkspacePlugin implements AlhambraPlugin {
  static const pluginId = 'test.workspace';

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Workspace test',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(
      ViewContribution(
        id: 'test.workspace.view',
        ownerId: pluginId,
        title: 'Workspace',
        defaultRegion: UiRegion.primarySidebar,
        builder: (_) => const Text('Workspace'),
      ),
    );
    context.ui.navigation.registerGroup(
      const NavigationGroup(id: 'test.workspace.group', title: 'Workspace'),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'test.workspace.destination',
        ownerId: pluginId,
        groupId: 'test.workspace.group',
        label: 'Workspace',
        viewId: 'test.workspace.view',
        contexts: {NavigationContext.workspace},
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}

final class _DelayedReadStore implements PluginNavigationPreferenceStore {
  _DelayedReadStore(this.value);

  final String value;
  final Completer<void> readStarted = Completer<void>();
  final Completer<void> releaseRead = Completer<void>();

  @override
  Future<String?> read(String key) async {
    readStarted.complete();
    await releaseRead.future;
    return value;
  }

  @override
  Future<void> write(String key, String value) async {}

  @override
  Future<void> remove(String key) async {}
}

final class _SerialWriteStore implements PluginNavigationPreferenceStore {
  final Completer<void> firstWriteStarted = Completer<void>();
  final Completer<void> releaseFirstWrite = Completer<void>();
  int activeWrites = 0;
  int maxConcurrentWrites = 0;
  String? value;

  @override
  Future<String?> read(String key) async => value;

  @override
  Future<void> write(String key, String nextValue) async {
    activeWrites++;
    if (activeWrites > maxConcurrentWrites) {
      maxConcurrentWrites = activeWrites;
    }
    if (!firstWriteStarted.isCompleted) {
      firstWriteStarted.complete();
      await releaseFirstWrite.future;
    }
    value = nextValue;
    activeWrites--;
  }

  @override
  Future<void> remove(String key) async {
    value = null;
  }
}

final class _MapBackend implements PluginNavigationPreferenceBackend {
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

void main() {
  test('workspace switch fences old routes and selects in the new scope', () async {
    final manager = PluginManager();
    await manager.activate(_WorkspacePlugin());
    final controller = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.workspace,
      workspaceId: 'workspace-a',
    );
    addTearDown(controller.dispose);

    final route = Uri.parse(
      '/workspaces/workspace-a/plugins/test.workspace/test.workspace.destination',
    );
    expect(controller.restoreLocation(route), isTrue);
    expect(controller.selectedContributionId, 'test.workspace.destination');

    controller.switchWorkspace('workspace-b');
    expect(controller.selectedContributionId, 'test.workspace.destination');
    expect(
      controller.currentUri?.path,
      '/workspaces/workspace-b/plugins/test.workspace/test.workspace.destination',
    );
    expect(controller.restoreLocation(route), isFalse);
    expect(
      controller.restoreLocation(
        Uri.parse(
          '/workspaces/workspace-b/plugins/test.workspace/test.workspace.destination',
        ),
      ),
      isTrue,
    );
  });

  test('preference storage is injected and persists destination only', () async {
    final manager = PluginManager();
    await manager.activate(_WorkspacePlugin());
    final store = MemoryPluginNavigationPreferenceStore();
    final controller = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.workspace,
      workspaceId: 'workspace-a',
    );
    addTearDown(controller.dispose);

    expect(
      controller.restoreLocation(
        Uri.parse(
          '/workspaces/workspace-a/plugins/test.workspace/test.workspace.destination?tab=private-view-state',
        ),
      ),
      isTrue,
    );
    await controller.persistSelection(store);

    final restored = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.workspace,
      workspaceId: 'workspace-a',
    );
    addTearDown(restored.dispose);
    expect(await restored.restoreSavedSelection(store), isTrue);
    expect(restored.currentUri?.queryParameters, isEmpty);

    restored.switchWorkspace('workspace-b');
    expect(await restored.restoreSavedSelection(store), isFalse);
  });

  test('stale preference read cannot override a workspace transition', () async {
    final manager = PluginManager();
    await manager.activate(_WorkspacePlugin());
    final controller = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.workspace,
      workspaceId: 'workspace-a',
    );
    addTearDown(controller.dispose);
    final store = _DelayedReadStore(
      '/workspaces/workspace-a/plugins/test.workspace/test.workspace.destination',
    );

    final restoration = controller.restoreSavedSelection(store);
    await store.readStarted.future;
    controller.switchWorkspace('workspace-b');
    store.releaseRead.complete();

    expect(await restoration, isFalse);
    expect(controller.workspaceId, 'workspace-b');
    expect(controller.currentUri?.path,
        '/workspaces/workspace-b/plugins/test.workspace/test.workspace.destination');
  });

  test('preference writes are serialized when persistence is triggered rapidly',
      () async {
    final manager = PluginManager();
    await manager.activate(_WorkspacePlugin());
    final controller = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.workspace,
      workspaceId: 'workspace-a',
    );
    addTearDown(controller.dispose);
    final store = _SerialWriteStore();

    final first = controller.persistSelection(store);
    await store.firstWriteStarted.future;
    final second = controller.persistSelection(store);
    store.releaseFirstWrite.complete();
    await Future.wait([first, second]);

    expect(store.maxConcurrentWrites, 1);
    expect(
      store.value,
      '/workspaces/workspace-a/plugins/test.workspace/test.workspace.destination',
    );
  });

  test('versioned preference store migrates legacy plain paths', () async {
    final backend = _MapBackend();
    const logicalKey = 'alhambra.plugin-navigation/workspace/workspace-a';
    const storageKey =
        'alhambra.plugin-navigation/alhambra.plugin-navigation%2Fworkspace%2Fworkspace-a';
    const destination =
        '/workspaces/workspace-a/plugins/test.workspace/test.workspace.destination';
    backend.values[storageKey] = destination;
    final store = VersionedPluginNavigationPreferenceStore(backend);

    expect(await store.read(logicalKey), destination);
    expect(
      backend.values[storageKey],
      contains('"schemaVersion":2'),
    );
    expect(backend.values[storageKey], contains('"destination"'));
  });

  test('versioned preference store namespaces keys and round trips', () async {
    final backend = _MapBackend();
    final store = VersionedPluginNavigationPreferenceStore(backend);
    const key = 'home/global';
    const destination = '/home/plugins/test.plugin/dashboard';

    await store.write(key, destination);
    expect(await store.read(key), destination);
    expect(backend.values.keys.single, startsWith(
      'alhambra.plugin-navigation/',
    ));
    expect(backend.values.values.single, contains('"schemaVersion":2'));
    await store.remove(key);
    expect(backend.values, isEmpty);
  });

  test('unknown future schema is preserved and fails closed', () async {
    final backend = _MapBackend();
    const key = 'alhambra.plugin-navigation/home/global';
    const storageKey =
        'alhambra.plugin-navigation/alhambra.plugin-navigation%2Fhome%2Fglobal';
    const futureValue = '{"schemaVersion":99,"destination":"/future"}';
    backend.values[storageKey] = futureValue;
    final store = VersionedPluginNavigationPreferenceStore(backend);

    expect(await store.read(key), isNull);
    expect(backend.values[storageKey], futureValue);
  });

  test('versioned preference store rejects query and non-path values', () async {
    final backend = _MapBackend();
    final store = VersionedPluginNavigationPreferenceStore(backend);

    await expectLater(
      store.write('home/global', '/home/plugins/test.plugin/view?token=secret'),
      throwsArgumentError,
    );
    await expectLater(
      store.write('home/global', 'https://example.com/path'),
      throwsArgumentError,
    );
    expect(backend.values, isEmpty);
  });

  test('workspace context cannot be switched through another context', () {
    final manager = PluginManager();
    final controller = PluginNavigationController(
      runtime: manager.runtime,
      context: NavigationContext.home,
    );
    addTearDown(controller.dispose);

    expect(() => controller.switchWorkspace('workspace-b'), throwsStateError);
  });
}
