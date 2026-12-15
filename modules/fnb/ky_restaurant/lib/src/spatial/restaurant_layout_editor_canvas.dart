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
    );
  }
}
