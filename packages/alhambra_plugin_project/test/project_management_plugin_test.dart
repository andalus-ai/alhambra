import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_project/alhambra_plugin_project.dart';
import 'package:alhambra_plugin_test/alhambra_plugin_test.dart';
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

ProjectPortfolioReadContext _context() => ProjectPortfolioReadContext(
      port: _ReadPort(),
      scope: ProjectStorageScope(
        tenantId: 'tenant-a',
        workspaceId: 'workspace-a',
        principalId: 'principal-a',
      ),
    );

void main() {
  group('ProjectManagementPlugin', () {
    test('declares stable identity and read-only capability', () {
      final plugin = ProjectManagementPlugin(
        readContext: _context(),
        sessionRevision: 'session-1',
      );

      expect(plugin.metadata.id, ProjectManagementPlugin.pluginId);
      expect(plugin.metadata.version, '0.1.0');
      expect(
        plugin.metadata.capabilities,
        contains(ProjectManagementPlugin.portfolioCapability),
      );
    });

    test('registers only its portfolio view and navigation', () async {
      final host = AlhambraPluginTestHost();
      final before = host.snapshot();

      await host.activate(
        ProjectManagementPlugin(
          readContext: _context(),
          sessionRevision: 'session-1',
        ),
      );

      final after = host.snapshot();
      expect(after.counts['views']! - before.counts['views']!, 1);
      expect(after.counts['navigation']! - before.counts['navigation']!, 1);
      expect(host.activePluginIds, contains(ProjectManagementPlugin.pluginId));

      await host.close();
      expect(host.snapshot().hasSameCountsAs(before), isTrue);
      expect(host.activePluginIds, isEmpty);
    });

    test('rejects an empty authenticated-session revision', () {
      expect(
        () => ProjectManagementPlugin(
          readContext: _context(),
          sessionRevision: '  ',
        ),
        throwsArgumentError,
      );
    });
  });
}
