import 'project_analytics_overview.dart';
import 'project_analytics_query.dart';

/// Host-owned analytics read port for the Project Dashboard presentation.
///
/// Implementations must enforce principal, tenant, workspace and capability
/// authorization on every request. A UI visibility decision is not an access
/// control. Implementations should return only the requested reporting window.
abstract interface class ProjectAnalyticsProvider {
  Future<ProjectAnalyticsOverview> loadOverview(ProjectAnalyticsQuery query);
}
