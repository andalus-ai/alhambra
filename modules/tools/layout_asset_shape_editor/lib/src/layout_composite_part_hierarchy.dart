import 'package:alhambra_layout_shape/layout_asset_shape.dart';
import 'package:flutter/material.dart';

/// Accessible, callback-driven part hierarchy for one composite definition.
///
/// Selection is reported as indices and is therefore valid only for the
/// supplied immutable definition revision.
class LayoutCompositePartHierarchy extends StatelessWidget {
  const LayoutCompositePartHierarchy({
    required this.definition,
    required this.catalog,
    required this.selectedIndices,
    required this.onSelectionChanged,
    super.key,
  });

  final LayoutCompositeShapeDefinition definition;
  final LayoutShapeCatalogSnapshot catalog;
  final Set<int> selectedIndices;
  final ValueChanged<Set<int>> onSelectionChanged;

  String? _resolvedName(LayoutShapePart part) {
    for (final asset in catalog.shapes) {
      if (asset.reference.assetId == part.shape.assetId &&
          asset.reference.version == part.shape.version) {
        return asset.displayName;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    definition.validated();
    catalog.validate();
    for (final index in selectedIndices) {
      if (index < 0 || index >= definition.parts.length) {
        throw RangeError.index(index, definition.parts, 'selectedIndex');
      }
    }
    return Semantics(
      container: true,
      label: 'Composite part hierarchy',
      child: ListView.builder(
        itemCount: definition.parts.length,
        itemBuilder: (context, index) {
          final part = definition.parts[index];
          final name = _resolvedName(part);
          final selected = selectedIndices.contains(index);
          return ListTile(
            key: ValueKey('composite-part-$index'),
            selected: selected,
            leading: Checkbox(
              value: selected,
              onChanged: (checked) {
                final next = {...selectedIndices};
                if (checked ?? false) {
                  next.add(index);
                } else {
                  next.remove(index);
                }
                onSelectionChanged(Set.unmodifiable(next));
              },
            ),
            title: Text(name ?? 'Missing shape asset'),
            subtitle: Text(
              '${part.shape.assetId} · v${part.shape.version}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            trailing: name == null
                ? const Tooltip(
                    message: 'The exact referenced asset version is unavailable',
                    child: Icon(Icons.warning_amber_rounded),
                  )
                : null,
            onTap: () {
              final next = {...selectedIndices};
              if (!next.add(index)) next.remove(index);
              onSelectionChanged(Set.unmodifiable(next));
            },
          );
        },
      ),
    );
  }
}
