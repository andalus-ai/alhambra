import 'package:flutter/foundation.dart';

/// A product-owned dashboard preset describing the ordered sections to show.
///
/// Profiles are compile-time host configuration. They are not plugin manifests,
/// authorization grants, or persisted user preferences.
@immutable
class DashboardProfile {
  DashboardProfile({
    required this.id,
    required Iterable<String> sectionIds,
  }) : sectionIds = List<String>.unmodifiable(sectionIds) {
    if (id.trim().isEmpty) {
      throw ArgumentError.value(id, 'id', 'Must not be empty.');
    }
    if (this.sectionIds.any((id) => id.trim().isEmpty)) {
      throw ArgumentError.value(sectionIds, 'sectionIds', 'IDs must not be empty.');
    }
    if (this.sectionIds.toSet().length != this.sectionIds.length) {
      throw ArgumentError.value(sectionIds, 'sectionIds', 'IDs must be unique.');
    }
  }

  final String id;

  /// Stable contribution IDs in the order selected by the product host.
  final List<String> sectionIds;
}

/// A compiled dashboard section supplied by a host after plugin composition.
///
/// The host adapts contributions from Alhambra's existing plugin runtime to
/// this presentation contract. This class deliberately does not register,
/// activate, authorize, or persist plugins.
@immutable
class DashboardSectionContribution {
  const DashboardSectionContribution({
    required this.id,
    required this.title,
    required this.builder,
    this.description,
  });

  final String id;
  final String title;
  final String? description;
  final WidgetBuilder builder;
}
