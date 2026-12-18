import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter/material.dart';
import 'package:ky_project_management/ky_project_management.dart';

/// Registers the asynchronous, read-only Project portfolio surface.
///
/// The host must construct [readContext] from one authenticated session.
/// Recreate this plugin instance when the principal, tenant or workspace
/// changes; [sessionRevision] must change with that context. The read port
/// remains responsible for authorizing every request.
///
/// This adapter deliberately does not expose the legacy route catalog,
/// demo-backed repositories, Project mutation workflows or persistence.
final class ProjectManagementPlugin implements AlhambraPlugin {
  ProjectManagementPlugin({
    required this.readContext,
    required this.sessionRevision,
  }) {
    if (sessionRevision.trim().isEmpty) {
      throw ArgumentError.value(
        sessionRevision,
        'sessionRevision',
        'must not be empty',
      );
    }
  }

  static const pluginId = 'andalus.project.management';
  static const portfolioViewId = 'andalus.project.management.portfolio';
  static const navigationGroupId = 'andalus.project.management';
  static const portfolioCapability = CapabilityId(
    'andalus.project.portfolio.read',
  );

  final ProjectPortfolioReadContext readContext;
  final String sessionRevision;

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Project Management',
        version: '0.1.0',
        description: 'Read-only project portfolio workspace.',
        author: 'Andalus AI',
        capabilities: [portfolioCapability],
      );

  @override
  Future<void> activate(PluginContext context) async {
    if (context.pluginId != pluginId) {
      throw StateError(
        'ProjectManagementPlugin activated with unexpected owner '
        '${context.pluginId}.',
      );
    }

    context.ui.views.register(
      ViewContribution(
        id: portfolioViewId,
        ownerId: pluginId,
        title: 'Projects',
        icon: Icons.work_outline,
        preferredPlacement: ViewPlacement.main,
        behavior: ViewBehavior.panel,
        builder: (_) => ProjectPortfolioReadHostScope(
          sessionRevision: sessionRevision,
          context: readContext,
          child: const ProjectPortfolioReadScreen(),
        ),
      ),
    );

    context.ui.navigation.registerGroup(
      const NavigationGroup(
        id: navigationGroupId,
        title: 'PROJECT',
        order: 45,
      ),
    );
    context.ui.navigation.register(
      const NavigationContribution(
        id: 'andalus.project.management.open_portfolio',
        ownerId: pluginId,
        groupId: navigationGroupId,
        label: 'Projects',
        icon: Icons.work_outline,
        viewId: portfolioViewId,
        contexts: {
          NavigationContext.home,
          NavigationContext.admin,
          NavigationContext.workspace,
        },
        order: 10,
      ),
    );
  }

  @override
  Future<void> deactivate(PluginContext context) async {
    // PluginManager unregisters every contribution owned by pluginId after
    // this hook. No plugin-owned resources are allocated by this adapter.
  }
}
