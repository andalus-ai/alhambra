import 'package:alhambra_layout_core/layout_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'restaurant_spatial_models.dart';

/// A lossless, geometry-only edit proposed by the Restaurant inspector.
///
/// The host must merge this patch into its current draft and persist it through
/// its own revision-checked command boundary. This widget never writes data.
class RestaurantLayoutGeometryPatch {
  const RestaurantLayoutGeometryPatch({
    required this.objectId,
    required this.bounds,
    required this.rotationDegrees,
  });

  final String objectId;
  final LayoutRect bounds;
  final double rotationDegrees;
}

/// Responsive inspector content for a selected Restaurant spatial object.
///
/// Geometry is editable because the current adapter round-trips bounds and
/// rotation. Table code, capacity and seat count are shown as read-only context
/// until the semantic command API is implemented in M13c.
class RestaurantLayoutInspector extends StatefulWidget {
  const RestaurantLayoutInspector({
    required this.object,
    required this.onGeometrySubmitted,
    this.table,
    this.seatCount = 0,
    this.title = 'Properties',
    super.key,
  }) : assert(
         object.kind != RestaurantSpatialObjectKind.table || table != null,
         'A table placement should be accompanied by its canonical table.',
       );

  final RestaurantSpatialObject object;
  final RestaurantTable? table;
  final int seatCount;
  final String title;
  final ValueChanged<RestaurantLayoutGeometryPatch> onGeometrySubmitted;

  @override
  State<RestaurantLayoutInspector> createState() =>
      _RestaurantLayoutInspectorState();
}

class _RestaurantLayoutInspectorState extends State<RestaurantLayoutInspector> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _xController;
  late final TextEditingController _yController;
  late final TextEditingController _widthController;
  late final TextEditingController _heightController;
  late final TextEditingController _rotationController;

  @override
  void initState() {
    super.initState();
    _initializeControllers();
  }

  void _initializeControllers() {
    final bounds = widget.object.bounds;
    _xController = TextEditingController(text: _format(bounds.left));
    _yController = TextEditingController(text: _format(bounds.top));
    _widthController = TextEditingController(text: _format(bounds.width));
    _heightController = TextEditingController(text: _format(bounds.height));
    _rotationController =
        TextEditingController(text: _format(widget.object.rotationDegrees));
  }

  @override
  void didUpdateWidget(covariant RestaurantLayoutInspector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.object.id != widget.object.id) {
      _syncControllers();
    }
  }

  void _syncControllers() {
    final bounds = widget.object.bounds;
    _xController.text = _format(bounds.left);
    _yController.text = _format(bounds.top);
    _widthController.text = _format(bounds.width);
    _heightController.text = _format(bounds.height);
    _rotationController.text = _format(widget.object.rotationDegrees);
  }

  String _format(double value) =>
      value == value.roundToDouble() ? value.toInt().toString() : value.toString();

  @override
  void dispose() {
    _xController.dispose();
    _yController.dispose();
    _widthController.dispose();
    _heightController.dispose();
    _rotationController.dispose();
    super.dispose();
  }

  double? _number(String value) {
    final parsed = double.tryParse(value.trim());
    return parsed != null && parsed.isFinite ? parsed : null;
  }

  String? _validateNumber(String? value, {bool positive = false}) {
    final parsed = value == null ? null : _number(value);
    if (parsed == null) return 'Enter a finite number';
    if (positive && parsed <= 0) return 'Must be greater than zero';
    return null;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final left = _number(_xController.text)!;
    final top = _number(_yController.text)!;
    final width = _number(_widthController.text)!;
    final height = _number(_heightController.text)!;
    final rotation = _number(_rotationController.text)!;
    widget.onGeometrySubmitted(
      RestaurantLayoutGeometryPatch(
        objectId: widget.object.id,
        bounds: LayoutRect(
          left: left,
          top: top,
          width: width,
          height: height,
        ),
        rotationDegrees: rotation,
      ),
    );
  }

  Widget _numberField({
    required String label,
    required String unit,
    required TextEditingController controller,
    bool positive = false,
  }) {
    return TextFormField(
      key: ValueKey('restaurant-layout-inspector-$label'),
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'[0-9.\-]')),
      ],
      decoration: InputDecoration(
        labelText: label,
        suffixText: unit,
        border: const OutlineInputBorder(),
        isDense: true,
      ),
      validator: (value) => _validateNumber(value, positive: positive),
    );
  }

  @override
  Widget build(BuildContext context) {
    final object = widget.object;
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 360 ? 2 : 1;
        return Card(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    object.kind.name.toUpperCase(),
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                  const SizedBox(height: 16),
                  _sectionTitle(context, 'Position and size'),
                  const SizedBox(height: 8),
                  GridView.count(
                    crossAxisCount: columns,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: columns == 2 ? 2.4 : 4.2,
                    children: [
                      _numberField(
                        label: 'X',
                        unit: 'mm',
                        controller: _xController,
                      ),
                      _numberField(
                        label: 'Y',
                        unit: 'mm',
                        controller: _yController,
                      ),
                      _numberField(
                        label: 'Width',
                        unit: 'mm',
                        controller: _widthController,
                        positive: true,
                      ),
                      _numberField(
                        label: 'Height',
                        unit: 'mm',
                        controller: _heightController,
                        positive: true,
                      ),
                      _numberField(
                        label: 'Rotation',
                        unit: 'deg',
                        controller: _rotationController,
                      ),
                    ],
                  ),
                  if (widget.table != null) ...[
                    const SizedBox(height: 20),
                    _sectionTitle(context, 'Table details'),
                    const SizedBox(height: 8),
                    _readOnlyRow(context, 'Table code', widget.table!.code),
                    _readOnlyRow(
                      context,
                      'Capacity',
                      widget.table!.capacity.toString(),
                    ),
                    _readOnlyRow(context, 'Seats', widget.seatCount.toString()),
                    const SizedBox(height: 4),
                    Text(
                      'Table details are managed through Restaurant commands.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.check),
                    label: const Text('Apply geometry'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _sectionTitle(BuildContext context, String value) => Text(
    value,
    style: Theme.of(context).textTheme.titleSmall,
  );

  Widget _readOnlyRow(BuildContext context, String label, String value) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: Theme.of(context).textTheme.titleSmall),
          ],
        ),
      );
}
