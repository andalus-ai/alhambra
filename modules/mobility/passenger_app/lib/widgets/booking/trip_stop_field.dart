import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/trip_stop_model.dart';

/// A single editable row inside the destination planner: dot/icon + label +
/// tappable field showing the chosen place (or a placeholder prompt).
class TripStopField extends StatelessWidget {
  final TripStop stop;
  final VoidCallback onTap;
  final VoidCallback? onRemove;

  const TripStopField({super.key, required this.stop, required this.onTap, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final isEmpty = stop.place == null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            _StopIndicator(type: stop.type),
            const SizedBox(width: 12),
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  isEmpty ? _placeholder(stop.type) : stop.place!.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13.5,
                    color: isEmpty ? AppColors.textSecondary : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            if (stop.type == TripStopType.waypoint && onRemove != null)
              IconButton(
                onPressed: onRemove,
                icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }

  String _placeholder(TripStopType type) {
    switch (type) {
      case TripStopType.pickup:
        return 'Set pickup location';
      case TripStopType.waypoint:
        return 'Add a stop';
      case TripStopType.destination:
        return 'Where to?';
    }
  }
}

class _StopIndicator extends StatelessWidget {
  final TripStopType type;
  const _StopIndicator({required this.type});

  @override
  Widget build(BuildContext context) {
    switch (type) {
      case TripStopType.pickup:
        return const Icon(Icons.circle, size: 12, color: AppColors.pickupMarker);
      case TripStopType.waypoint:
        return const Icon(Icons.circle, size: 10, color: AppColors.warning);
      case TripStopType.destination:
        return const Icon(Icons.location_on_rounded, size: 18, color: AppColors.dropoffMarker);
    }
  }
}
