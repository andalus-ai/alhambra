import 'package:alhambra_layout_core/layout_core.dart';
import 'package:alhambra_layout_editor/layout_editor.dart';
import 'package:flutter/material.dart';

import 'restaurant_layout_component_registry.dart';
import 'restaurant_spatial_models.dart';

/// Restaurant composition wrapper around the shared Alhambra layout canvas.
///
/// It contributes Restaurant renderers only; selection, viewport transforms,
/// gestures and local history remain owned by the shared editor package.
class RestaurantLayoutEditorCanvas extends StatelessWidget {
  const RestaurantLayoutEditorCanvas({
    required this.document,
    required this.spatialDocument,
    required this.onDocumentChanged,
    this.selectedNodeIds = const [],
    this.onSelectionChanged,
    this.gridSize = 100,
    this.showGrid = true,
    this.backgroundColor = const Color(0xFFF8FAFC),
    super.key,
  });

  final LayoutDocument document;
  final RestaurantSpatialDocument spatialDocument;
  final ValueChanged<LayoutDocument> onDocumentChanged;
  final List<String> selectedNodeIds;
  final ValueChanged<List<String>>? onSelectionChanged;
  final double gridSize;
  final bool showGrid;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        RestaurantArea? area;
        for (final candidate in spatialDocument.areas) {
          if (candidate.id == document.id) {
            area = candidate;
            break;
          }
        }

        if (area == null) {
          return const Center(child: Text('Restaurant area not found'));
        }

        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final canFit =
            width.isFinite &&
            height.isFinite &&
            width > 0 &&
            height > 0 &&
            area.bounds.width > 0 &&
            area.bounds.height > 0;

        var scale = 1.0;
        var translation = Offset.zero;
        if (canFit) {
          final widthScale = width / area.bounds.width;
          final heightScale = height / area.bounds.height;
          scale = (widthScale < heightScale ? widthScale : heightScale)
              .clamp(0.01, 8.0)
              .toDouble();
          translation = Offset(
            (width - area.bounds.width * scale) / 2,
            (height - area.bounds.height * scale) / 2,
          );
        }

        return LayoutEditorCanvas(
          document: document,
          registry: RestaurantLayoutComponentRegistry.fromDocument(
            spatialDocument,
          ),
          onDocumentChanged: onDocumentChanged,
          selectedNodeIds: selectedNodeIds,
          onSelectionChanged: onSelectionChanged,
          gridSize: gridSize,
          showGrid: showGrid,
          backgroundColor: backgroundColor,
          initialScale: scale,
          minScale: 0.01,
          initialTranslation: translation,
        );
      },
    );
  }
}
