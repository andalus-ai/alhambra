import 'package:alhambra_plugin_project/alhambra_plugin_project.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_project_management/ky_project_management.dart';

final class _ReadPort implements ProjectPortfolioReadPort {
  @override
  Future<List<ProjectPortfolioRecord>> readPortfolio({
    required ProjectStorageScope scope,
  }) async => const [];

  @override
  Future<ProjectPortfolioRecord?> readProject({
    required ProjectStorageScope scope,
    required String projectId,
  }) async => null;
}

void main() {
  group('ProjectManagementPluginPack', () {
    test('creates one plugin bound to the supplied session context', () {
      final context = ProjectPortfolioReadContext(
        port: _ReadPort(),
        scope: ProjectStorageScope(
          tenantId: 'tenant-a',
          workspaceId: 'workspace-a',
          principalId: 'principal-a',
        ),
      );

      final plugins = ProjectManagementPluginPack.create(
        readContext: context,
        sessionRevision: 'session-revision-a',
      );

      expect(plugins, hasLength(1));
      final plugin = plugins.single as ProjectManagementPlugin;
      expect(plugin.readContext, same(context));
      expect(plugin.sessionRevision, 'session-revision-a');
      expect(plugin.metadata.id, ProjectManagementPlugin.pluginId);
    });

    test('returns an immutable list for host composition', () {
      final plugins = ProjectManagementPluginPack.create(
        readContext: ProjectPortfolioReadContext(
          port: _ReadPort(),
          scope: ProjectStorageScope(
            tenantId: 'tenant-a',
            workspaceId: 'workspace-a',
            principalId: 'principal-a',
          ),
        ),
        sessionRevision: 'session-revision-a',
      );

      final plugin = plugins.single as ProjectManagementPlugin;
      expect(
        () => plugins.add(
          ProjectManagementPlugin(
            readContext: plugin.readContext,
            sessionRevision: 'session-revision-b',
          ),
        ),
        throwsUnsupportedError,
      );
    });

    test('each session composition receives a distinct plugin instance', () {
      final context = ProjectPortfolioReadContext(
        port: _ReadPort(),
        scope: ProjectStorageScope(
          tenantId: 'tenant-a',
          workspaceId: 'workspace-a',
          principalId: 'principal-a',
        ),
      );

      final first = ProjectManagementPluginPack.create(
        readContext: context,
        sessionRevision: 'session-a',
      ).single;
      final second = ProjectManagementPluginPack.create(
        readContext: context,
        sessionRevision: 'session-b',
      ).single;

      expect(identical(first, second), isFalse);
      expect((first as ProjectManagementPlugin).sessionRevision, 'session-a');
      expect((second as ProjectManagementPlugin).sessionRevision, 'session-b');
    });
  });
}
