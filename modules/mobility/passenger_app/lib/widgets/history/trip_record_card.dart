import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/trip_record_model.dart';
import '../common/status_pill.dart';

final _currencyFmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _dateFmt = DateFormat('d MMM, HH:mm');

/// Reusable card summarizing a single trip, used in Ride History and as the
/// hero card on the Ride Completion screen.
class TripRecordCard extends StatelessWidget {
  final TripRecord trip;
  final VoidCallback? onTap;
  final Widget? trailing;

  const TripRecordCard({super.key, required this.trip, this.onTap, this.trailing});

  Color get _statusColor {
    switch (trip.status) {
      case TripRecordStatus.completed:
        return AppColors.success;
      case TripRecordStatus.cancelled:
        return AppColors.danger;
      case TripRecordStatus.upcoming:
        return AppColors.primary;
    }
  }

  String get _statusLabel {
    switch (trip.status) {
      case TripRecordStatus.completed:
        return 'Completed';
      case TripRecordStatus.cancelled:
        return 'Cancelled';
      case TripRecordStatus.upcoming:
        return 'Upcoming';
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(trip.rideOptionName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
                ),
                StatusPill(label: _statusLabel, color: _statusColor),
              ],
            ),
            const SizedBox(height: 8),
            _RouteLine(pickup: trip.pickupTitle, destination: trip.destinationTitle),
            const SizedBox(height: 10),
            Row(
              children: [
                Text(_dateFmt.format(trip.completedAt),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                const Spacer(),
                Text(_currencyFmt.format(trip.fareTotal),
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
              ],
            ),
            if (trailing != null) ...[const SizedBox(height: 10), trailing!],
          ],
        ),
      ),
    );
  }
}

class _RouteLine extends StatelessWidget {
  final String pickup;
  final String destination;
  const _RouteLine({required this.pickup, required this.destination});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            const Icon(Icons.circle, size: 8, color: AppColors.pickupMarker),
            Container(width: 1.4, height: 18, color: AppColors.surfaceMuted),
            const Icon(Icons.location_on_rounded, size: 12, color: AppColors.dropoffMarker),
          ],
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(pickup, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              Text(destination, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
            ],
          ),
        ),
      ],
    );
  }
}
