import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_ui/alhambra_ui.dart';

/// Host-owned labels for a resolved dashboard widget contribution.
final class DashboardSectionMetadata {
  const DashboardSectionMetadata({
    required this.title,
    this.description,
  });

  final String title;
  final String? description;
}

/// Adapts already-resolved plugin UI contributions to the dashboard UI API.
///
/// Pass the output of UiSurfaceResolver.resolve, not the raw registry. This
/// preserves the runtime's scope, predicate, policy and ordering decisions.
/// Only custom-widget contributions on surfaceId with host-supplied metadata
/// are exposed as dashboard sections.
List<DashboardSectionContribution> dashboardSectionsFromResolvedUiContributions({
  required Iterable<UiContribution> contributions,
  required String surfaceId,
  required UiContributionContext context,
  required Map<String, DashboardSectionMetadata> metadataByContributionId,
}) {
  final sections = <DashboardSectionContribution>[];

  for (final contribution in contributions) {
    if (contribution.surfaceId != surfaceId ||
        contribution is! UiCustomWidgetContribution) {
      continue;
    }

    final metadata = metadataByContributionId[contribution.id];
    if (metadata == null) continue;

    sections.add(
      DashboardSectionContribution(
        id: contribution.id,
        title: metadata.title,
        description: metadata.description,
        builder: (buildContext) =>
            contribution.builder(buildContext, context),
      ),
    );
  }

  return List<DashboardSectionContribution>.unmodifiable(sections);
}
