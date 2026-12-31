import 'package:alhambra_ui/alhambra_ui.dart';

/// Composes host-owned navigation sections with capability contributions.
///
/// Section order follows first appearance: host sections first, then module
/// contributions in the order supplied by the host. Matching section IDs
/// append items; conflicting labels and duplicate item IDs are rejected.
abstract final class AdminNavigationComposer {
  static List<NavigationSection> compose({
    required List<NavigationSection> hostSections,
    List<NavigationSection> contributions = const [],
  }) {
    final sectionsById = <String, NavigationSection>{};
    final orderedIds = <String>[];
    final itemIds = <String>{};

    for (final section in [...hostSections, ...contributions]) {
      final sectionId = section.id.trim();
      if (sectionId.isEmpty) {
        throw ArgumentError.value(section.id, 'section.id', 'Must not be empty.');
      }

      final existing = sectionsById[sectionId];
      if (existing == null) {
        orderedIds.add(sectionId);
        sectionsById[sectionId] = NavigationSection(
          id: sectionId,
          label: section.label,
          items: List<NavigationItem>.unmodifiable(section.items),
        );
      } else {
        if (existing.label != section.label) {
          throw ArgumentError(
            'Navigation section "' + sectionId + '" has conflicting labels.',
          );
        }
        sectionsById[sectionId] = NavigationSection(
          id: sectionId,
          label: existing.label,
          items: List<NavigationItem>.unmodifiable([
            ...existing.items,
            ...section.items,
          ]),
        );
      }

      for (final item in section.items) {
        final itemId = item.id.trim();
        if (itemId.isEmpty) {
          throw ArgumentError.value(item.id, 'item.id', 'Must not be empty.');
        }
        if (!itemIds.add(itemId)) {
          throw ArgumentError('Duplicate admin navigation item ID "' + itemId + '".');
        }
      }
    }

    return List<NavigationSection>.unmodifiable([
      for (final id in orderedIds)
        if (sectionsById[id]!.items.isNotEmpty) sectionsById[id]!,
    ]);
  }
}
