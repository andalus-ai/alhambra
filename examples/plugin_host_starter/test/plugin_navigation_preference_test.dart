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
