/// Full trip summary shown at ride completion (2.14) and reused as a row
/// in ride history (2.18).
class TripRecord {
  final String id;
  final String rideOptionName;
  final String pickupTitle;
  final String destinationTitle;
  final DateTime completedAt;
  final double distanceKm;
  final int durationMinutes;
  final double fareTotal;
  final String paymentMethodLabel;
  final TripRecordStatus status;
  final double? passengerRating;

  const TripRecord({
    required this.id,
    required this.rideOptionName,
    required this.pickupTitle,
    required this.destinationTitle,
    required this.completedAt,
    required this.distanceKm,
    required this.durationMinutes,
    required this.fareTotal,
    required this.paymentMethodLabel,
    this.status = TripRecordStatus.completed,
    this.passengerRating,
  });
}

enum TripRecordStatus { completed, cancelled, upcoming }
