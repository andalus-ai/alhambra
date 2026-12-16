import 'package:alhambra_layout_core/layout_core.dart' show LayoutMetadataAssetReference;
import 'package:alhambra_layout_shape/layout_asset_shape.dart';
import 'package:flutter/material.dart';
import 'layout_composite_shape_editing.dart';

/// Callback-driven editor for the parts of one unpublished composite shape.
class LayoutCompositeShapeInspector extends StatefulWidget {
  const LayoutCompositeShapeInspector({
    required this.definition, required this.catalog,
    required this.onChanged, required this.onChangeEnd,
    this.selectedPartIndex = 0, this.onSelectedPartChanged, super.key,
  });
  final LayoutCompositeShapeDefinition definition;
  final LayoutShapeCatalogSnapshot catalog;
  final ValueChanged<LayoutCompositeShapeDefinition> onChanged;
  final ValueChanged<LayoutCompositeShapeDefinition> onChangeEnd;
  final int selectedPartIndex;
  final ValueChanged<int?>? onSelectedPartChanged;
  @override
  State<LayoutCompositeShapeInspector> createState() => _LayoutCompositeShapeInspectorState();
}

class _LayoutCompositeShapeInspectorState extends State<LayoutCompositeShapeInspector> {
  late int _selected = widget.selectedPartIndex;
  LayoutCompositeShapeDefinition? _draft;
  LayoutCompositeShapeDefinition get _current => _draft ?? widget.definition;

  @override
  void didUpdateWidget(covariant LayoutCompositeShapeInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.definition, widget.definition)) {
      final accepted = identical(widget.definition, _draft);
      _draft = null;
      if (!accepted) _selected = widget.selectedPartIndex;
    }
    _selected = _selected.clamp(0, _current.parts.length - 1).toInt();
  }

  void _emit(LayoutCompositeShapeDefinition next) {
    setState(() => _draft = next);
    widget.onChanged(next);
    widget.onChangeEnd(next);
  }

  void _select(int index) {
    setState(() => _selected = index);
    widget.onSelectedPartChanged?.call(index);
  }

  LayoutShapeAssetDefinition? _resolve(LayoutMetadataAssetReference reference) {
    for (final shape in widget.catalog.shapes) {
      if (shape.reference.assetId == reference.assetId &&
          shape.reference.version == reference.version) return shape;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final definition = _current;
    final selected = _selected.clamp(0, definition.parts.length - 1).toInt();
    final part = definition.parts[selected];
    final resolved = _resolve(part.shape);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Composite parts', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        for (var index = 0; index < definition.parts.length; index++)
          ListTile(
            selected: index == selected,
            leading: const Icon(Icons.widgets_outlined),
            title: Text(_partTitle(definition.parts[index], index)),
            subtitle: Text(_resolve(definition.parts[index].shape) == null
                ? 'Missing exact asset version' : 'Version-pinned component'),
            onTap: () => _select(index),
          ),
        const Divider(),
        Text('Selected part ${selected + 1}', style: Theme.of(context).textTheme.titleSmall),
        Text(resolved?.displayName ?? 'Unavailable asset'),
        Text('${part.shape.assetId} · v${part.shape.version}'),
        _numberControl('Left', part.left, (v) => _update(left: v)),
        _numberControl('Top', part.top, (v) => _update(top: v)),
        _numberControl('Width', part.width, (v) => _update(width: v), min: 0.01),
        _numberControl('Height', part.height, (v) => _update(height: v), min: 0.01),
        _numberControl('Rotation', part.rotationDegrees,
            (v) => _update(rotationDegrees: v), min: -180, max: 180),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: selected <= 0 ? null : () => _reorder(selected, selected - 1),
            icon: const Icon(Icons.arrow_upward), label: const Text('Move earlier'),
          ),
          OutlinedButton.icon(
            onPressed: selected >= definition.parts.length - 1 ? null : () => _reorder(selected, selected + 1),
            icon: const Icon(Icons.arrow_downward), label: const Text('Move later'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              try {
                _emit(LayoutCompositeShapeEditing.duplicatePart(definition, partIndex: selected));
                _select(definition.parts.length);
              } on ArgumentError {
                _showMessage(context, 'The duplicate would exceed the canvas.');
              }
            },
            icon: const Icon(Icons.copy), label: const Text('Duplicate'),
          ),
          OutlinedButton.icon(
            onPressed: definition.parts.length <= 1 ? null : () {
              _emit(LayoutCompositeShapeEditing.removePart(definition, partIndex: selected));
              _select(selected == 0 ? 0 : selected - 1);
            },
            icon: const Icon(Icons.delete_outline), label: const Text('Remove'),
          ),
        ]),
        const Divider(),
        Text('Arrange', style: Theme.of(context).textTheme.titleSmall),
        Wrap(spacing: 8, runSpacing: 8, children: [
          _arrangeButton(context, 'Align left', () => LayoutCompositeShapeEditing.alignLeft(definition)),
          _arrangeButton(context, 'Align top', () => LayoutCompositeShapeEditing.alignTop(definition)),
          _arrangeButton(context, 'Distribute horizontally', () => LayoutCompositeShapeEditing.distributeHorizontally(definition)),
          _arrangeButton(context, 'Distribute vertically', () => LayoutCompositeShapeEditing.distributeVertically(definition)),
        ]),
      ],
    );
  }

  Widget _numberControl(String label, double value, ValueChanged<double> onChanged,
      {double min = 0, double max = 1}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('$label: ${value.toStringAsFixed(3)}'),
      Slider(value: value.clamp(min, max).toDouble(), min: min, max: max, onChanged: onChanged, onChangeEnd: (_) => widget.onChangeEnd(_current)),
    ],
  );

  Widget _arrangeButton(BuildContext context, String label,
      LayoutCompositeShapeDefinition Function() action) => OutlinedButton(
    onPressed: () {
      try { _emit(action()); }
      on ArgumentError { _showMessage(context, 'This arrangement is not valid for the current parts.'); }
    },
    child: Text(label),
  );

  void _reorder(int from, int to) {
    _emit(LayoutCompositeShapeEditing.reorderPart(_current, fromIndex: from, toIndex: to));
    _select(to);
  }

  void _update({double? left, double? top, double? width, double? height, double? rotationDegrees}) {
    try {
      final next = LayoutCompositeShapeEditing.updatePart(_current, partIndex: _selected,
          left: left, top: top, width: width, height: height, rotationDegrees: rotationDegrees);
      setState(() => _draft = next);
      widget.onChanged(next);
    } on ArgumentError {
      // Invalid transient geometry is rejected; the last valid draft remains.
    }
  }

  static String _partTitle(LayoutShapePart part, int index) =>
      'Part ${index + 1} · ${part.shape.assetId}';

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text(message)));
  }
}
