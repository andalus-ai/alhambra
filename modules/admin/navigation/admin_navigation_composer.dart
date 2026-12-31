import 'package:alhambra_ui/alhambra_ui.dart';

/// Deterministically composes host navigation with capability contributions.
///
/// Host sections come first. Contributions retain their supplied order;
/// matching section IDs append items. IDs are validated to prevent collisions.
abstract final class AdminNavigationComposer {
  static List<NavigationSection> compose({
    required List<NavigationSection> hostSections,
    List<NavigationSection> contributions = const [],
  }) {
    final byId = <String, NavigationSection>{};
    final order = <String>[];
    final itemIds = <String>{};

    for (final section in [...hostSections, ...contributions]) {
      final id = section.id.trim();
      if (id.isEmpty) {
        throw ArgumentError.value(section.id, 'section.id', 'Must not be empty.');
      }
      final existing = byId[id];
      if (existing == null) {
        order.add(id);
        byId[id] = NavigationSection(
          id: id,
          label: section.label,
          items: List.unmodifiable(section.items),
        );
      } else {
        if (existing.label != section.label) {
          throw ArgumentError('Conflicting labels for navigation section "' + id + '".');
        }
        byId[id] = NavigationSection(
          id: id,
          label: existing.label,
          items: List.unmodifiable([...existing.items, ...section.items]),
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

    return List.unmodifiable([
      for (final id in order)
        if (byId[id]!.items.isNotEmpty) byId[id]!,
    ]);
  }
}
