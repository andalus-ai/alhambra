import 'package:flutter/material.dart';

import 'project_portfolio_record.dart';

export 'project_portfolio_record.dart';

/// Transitional Flutter-facing subtype retained for existing Project screens.
///
/// New host adapters and reusable services should depend on
/// [ProjectPortfolioRecord] instead.
class ProjectPortfolioItem extends ProjectPortfolioRecord {
  const ProjectPortfolioItem({
    required super.id,
    required super.name,
    required super.owner,
    required super.client,
    required super.startDate,
    required super.endDate,
    required super.progress,
    required super.budgetUsed,
    required super.health,
    required super.milestones,
    super.businessDomain = 'General Business',
    super.summary = '',
    super.sponsor = '',
    super.risks = const [],
    super.team = const [],
    super.timelineTaskIds = const [],
    super.customAttributes = const [],
  });
}

extension ProjectHealthPresentation on ProjectHealth {
  String get label {
    switch (this) {
      case ProjectHealth.onTrack:
        return 'On Track';
      case ProjectHealth.atRisk:
        return 'At Risk';
      case ProjectHealth.blocked:
        return 'Blocked';
    }
  }

  IconData get icon {
    switch (this) {
      case ProjectHealth.onTrack:
        return Icons.check_circle_outline;
      case ProjectHealth.atRisk:
        return Icons.warning_amber_rounded;
      case ProjectHealth.blocked:
        return Icons.block_outlined;
    }
  }

  Color color(ColorScheme colorScheme) {
    switch (this) {
      case ProjectHealth.onTrack:
        return Colors.green.shade700;
      case ProjectHealth.atRisk:
        return Colors.orange.shade700;
      case ProjectHealth.blocked:
        return colorScheme.error;
    }
  }
}
