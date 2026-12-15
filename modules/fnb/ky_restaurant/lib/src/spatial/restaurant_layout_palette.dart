import 'package:flutter/material.dart';

import 'restaurant_layout_component_catalog.dart';
import 'restaurant_spatial_models.dart';

/// Touch-friendly Restaurant palette that emits domain-safe placement drafts.
///
/// The host decides where to place the item and how to merge/persist the
/// returned table, seats and spatial object into its current draft.
class RestaurantLayoutPalette extends StatelessWidget {
  const RestaurantLayoutPalette({
    required this.onPlacementRequested,
    required this.createId,
    required this.createTableCode,
    super.key,
    this.definitions = RestaurantLayoutComponentCatalog.definitions,
    this.compact = false,
  });

  final ValueChanged<RestaurantLayoutPlacementDraft> onPlacementRequested;
  final String Function() createId;
  final String Function() createTableCode;
  final List<RestaurantLayoutComponentDefinition> definitions;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final children = [
      for (final definition in definitions)
        SizedBox(
          width: compact ? 112 : 148,
          child: Semantics(
            button: true,
            label: 'Add ${definition.label}',
            child: OutlinedButton(
              onPressed: () {
                onPlacementRequested(
                  RestaurantLayoutPlacementFactory.create(
                    kind: definition.kind,
                    areaId: '',
                    origin: const _PaletteOrigin.zero(),
                    createId: createId,
                    createTableCode: createTableCode,
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 10,
                ),
              ),
              child: Text(definition.label),
            ),
          ),
        ),
    ];

    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: children,
        ),
      ),
    );
  }
}

/// Internal marker used only to keep palette construction independent of
/// canvas coordinates. Hosts should use [RestaurantLayoutPlacementFactory]
/// with the selected world-space insertion point for actual placement.
final class _PaletteOrigin extends Object {
  const _PaletteOrigin.zero();
}
