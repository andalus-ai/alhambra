import 'package:flutter/material.dart';

import 'dashboard_profile.dart';
import 'dashboard_section.dart';

/// Renders the host-selected dashboard sections in the profile's stable order.
///
/// Contributions not selected by [profile] are not rendered. Missing
/// contribution IDs are ignored so optional modules can be absent from a
/// product bundle without breaking the dashboard.
class DashboardComposition extends StatelessWidget {
  const DashboardComposition({
    required this.profile,
    required this.contributions,
    this.sectionSpacing = 24,
    this.emptyBuilder,
    super.key,
  }) : assert(sectionSpacing >= 0);

  final DashboardProfile profile;
  final List<DashboardSectionContribution> contributions;
  final double sectionSpacing;
  final WidgetBuilder? emptyBuilder;

  /// Resolves the profile against the available compiled contributions.
  ///
  /// The first contribution for a duplicate ID wins. This deterministic
  /// behavior prevents accidental duplicate rendering while allowing the
  /// host to report registration conflicts at its composition boundary.
  List<DashboardSectionContribution> resolveSections() {
    final byId = <String, DashboardSectionContribution>{};
    for (final contribution in contributions) {
      byId.putIfAbsent(contribution.id, () => contribution);
    }
    return [
      for (final id in profile.sectionIds)
        if (byId[id] case final contribution?) contribution,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final sections = resolveSections();
    if (sections.isEmpty) {
      return emptyBuilder?.call(context) ?? const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < sections.length; index++) ...[
          if (index > 0) SizedBox(height: sectionSpacing),
          DashboardSection(
            title: sections[index].title,
            description: sections[index].description,
            child: Builder(builder: sections[index].builder),
          ),
        ],
      ],
    );
  }
}
