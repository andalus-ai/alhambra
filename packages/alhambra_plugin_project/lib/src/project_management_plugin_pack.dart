import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:ky_project_management/ky_project_management.dart';

import 'project_management_plugin.dart';

/// Creates the optional compiled Project domain plugin pack.
///
/// Hosts decide whether to include this pack in
/// [injectedDomainPluginPacksProvider]. This factory does not activate
/// plugins, create a runtime or retain session state.
abstract final class ProjectManagementPluginPack {
  static List<AlhambraPlugin> create({
    required ProjectPortfolioReadContext readContext,
    required String sessionRevision,
  }) {
    return List<AlhambraPlugin>.unmodifiable([
      ProjectManagementPlugin(
        readContext: readContext,
        sessionRevision: sessionRevision,
      ),
    ]);
  }
}
