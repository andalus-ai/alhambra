import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import '../models/place_model.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/map/map_view_widget.dart';

/// 2.4 Maps & Location — Manual pin placement
/// Lets the passenger drag the map under a fixed center pin to fine-tune an
/// exact pickup/drop-off point, then confirms to return a [PlaceModel].
/// Since [MapViewWidget] is a stylized (non-interactive-tile) map, "dragging"
/// is simulated via pan gestures that nudge the pin's implied coordinates —
/// swap for a real interactive map later without changing the call site.
class PinLocationPickerScreen extends StatefulWidget {
  final String title;
  const PinLocationPickerScreen({super.key, this.title = 'Set exact location'});

  @override
  State<PinLocationPickerScreen> createState() => _PinLocationPickerScreenState();
}

class _PinLocationPickerScreenState extends State<PinLocationPickerScreen> {
  Offset _dragOffset = Offset.zero;
  bool _dragging = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onPanStart: (_) => setState(() => _dragging = true),
              onPanUpdate: (details) => setState(() => _dragOffset += details.delta),
              onPanEnd: (_) => setState(() => _dragging = false),
              child: MapViewWidget(markers: const []),
            ),
          ),
          // Fixed center pin — the map moves underneath it conceptually.
          Center(
            child: Transform.translate(
              offset: Offset(0, _dragging ? -6 : 0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on_rounded, color: AppColors.dropoffMarker, size: 44),
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: const BoxDecoration(color: Colors.black26, shape: BoxShape.circle),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: SafeArea(
              top: false,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 16)],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.pin_drop_rounded, color: AppColors.primary, size: 18),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text('Drag the map to move the pin', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Lat ${(-6.9147 + _dragOffset.dy * 0.00002).toStringAsFixed(5)}, '
                      'Lng ${(107.6098 + _dragOffset.dx * 0.00002).toStringAsFixed(5)}',
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    AppPrimaryButton(
                      label: 'Confirm this location',
                      icon: Icons.check_rounded,
                      onPressed: () {
                        Navigator.of(context).pop(
                          PlaceModel(
                            id: 'manual_pin_${DateTime.now().millisecondsSinceEpoch}',
                            title: 'Pinned location',
                            subtitle: 'Manually placed on map',
                            lat: -6.9147 + _dragOffset.dy * 0.00002,
                            lng: 107.6098 + _dragOffset.dx * 0.00002,
                            label: PlaceLabel.searchResult,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
