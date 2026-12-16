import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter/material.dart';

/// Precise physical dimensions for the selected image node.
///
/// The callback reports millimetres only; the host owns conversion to the
/// shared editor's world geometry and its atomic history transaction.
class LayoutImagePhysicalSizeInspector extends StatelessWidget {
  const LayoutImagePhysicalSizeInspector({
    required this.widthMm,
    required this.heightMm,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  final double widthMm;
  final double heightMm;
  final ValueChanged<Size> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Physical size', style: Theme.of(context).textTheme.titleMedium),
          Row(
            children: [
              Expanded(child: _dimensionField(
                'Width (mm)', widthMm, (next) => onChanged(Size(next, heightMm)),
              )),
              const SizedBox(width: 12),
              Expanded(child: _dimensionField(
                'Height (mm)', heightMm, (next) => onChanged(Size(widthMm, next)),
              )),
            ],
          ),
          Text(
            'Values are in millimetres. The host applies them to the selected '
            'node as one geometry/history update.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      );

  Widget _dimensionField(
    String label,
    double current,
    ValueChanged<double> onSubmit,
  ) =>
      TextFormField(
        key: ValueKey('$label-$current'),
        initialValue: current.toStringAsFixed(2),
        enabled: enabled,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: label),
        onFieldSubmitted: (raw) {
          final parsed = double.tryParse(raw);
          if (parsed != null && parsed.isFinite && parsed > 0) {
            onSubmit(parsed);
          }
        },
      );
}
