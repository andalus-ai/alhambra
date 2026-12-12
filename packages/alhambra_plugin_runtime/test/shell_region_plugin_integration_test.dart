import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';

class _ProjectPlugin implements AlhambraPlugin {
  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: 'alhambra.project',
        name: 'Project',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(
      ViewContribution(
        id: 'project.overview',
        ownerId: metadata.id,
        title: 'Project overview',
        preferredPlacement: ViewPlacement.sidebar,
        builder: (_) => const Text('Project overview contribution'),
      ),
    );
    context.ui.shellRegions.register(
      ShellRegionContribution(
        id: 'project.home.overview',
        regionId: ShellRegions.primarySidebar,
        kind: ShellRegionContentKind.view,
        targetViewId: 'project.overview',
        owner: ContributionOwner(id: metadata.id),
      ),
    );
  }
}

class _InvalidProjectPlugin implements AlhambraPlugin {
  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: 'alhambra.project.invalid',
        name: 'Invalid Project',
        version: '1.0.0',
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.shellRegions.register(
      const ShellRegionContribution(
        id: 'project.invalid.sidebar',
        regionId: ShellRegions.primarySidebar,
        kind: ShellRegionContentKind.widget,
        owner: ContributionOwner(id: 'alhambra.project.invalid'),
      ),
    );
    context.ui.shellRegions.register(
      const ShellRegionContribution(
        id: 'project.invalid.main',
        regionId: ShellRegions.main,
        kind: ShellRegionContentKind.widget,
        owner: ContributionOwner(id: 'alhambra.project.invalid'),
      ),
    );
  }
}

void main() {
  group('Plugin shell-region activation integration', () {
    late PluginManager manager;

    setUp(() {
      manager = PluginManager();
    });

    test('activates a feature plugin and resolves its shell contribution', () async {
      await manager.activate(_ProjectPlugin());

      final resolved = manager.runtime.shellRegionResolver.resolve(
        ShellRegions.primarySidebar,
      );

      expect(resolved.visible, isTrue);
      expect(resolved.contributions, hasLength(1));
      expect(resolved.contributions.single.id, 'project.home.overview');
      expect(
        resolved.contributions.single.targetViewId,
        'project.overview',
      );
      expect(manager.runtime.views.get('project.overview'), isNotNull);

      // The host can mount the same resolved view in either HomeShell or
      // AdminShell; the feature plugin has no dependency on either preset.
      final featureView = manager.runtime.views.get('project.overview');
      expect(featureView, isNotNull);

      await manager.deactivate('alhambra.project');
      expect(
        manager.runtime.shellRegionResolver
            .resolve(ShellRegions.primarySidebar)
            .contributions,
        isEmpty,
      );
      expect(manager.runtime.views.get('project.overview'), isNull);
    });

    test('rejects contributions to protected shell regions', () async {
      await expectLater(
        manager.activate(_InvalidProjectPlugin()),
        throwsA(isA<StateError>()),
      );
      expect(
        manager.runtime.shellRegionRegistry.allContributions,
        isEmpty,
      );
    });
  });
}
