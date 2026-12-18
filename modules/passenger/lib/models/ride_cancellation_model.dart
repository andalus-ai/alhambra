/// Stable cancellation contract shared by Passenger UI and repository adapters.
/// Labels are resolved from the Passenger localization catalog at the UI edge.
enum RideCancellationReason {
  changedPlans('changed_plans'),
  driverTakingTooLong('driver_taking_too_long'),
  pickupLocationIncorrect('pickup_location_incorrect'),
  fareTooHigh('fare_too_high'),
  bookedByMistake('booked_by_mistake'),
  other('other');

  const RideCancellationReason(this.code);
  final String code;
}

enum RideCancellationInitiator {
  passenger('passenger'),
  driver('driver'),
  system('system');

  const RideCancellationInitiator(this.code);
  final String code;
}

/// Locale-neutral cancellation facts. This in-memory demo contract is not a
/// persisted audit record; a backend must assign authoritative IDs/timestamps.
class RideCancellation {
  const RideCancellation({
    required this.reason,
    required this.initiator,
    required this.requestedAt,
  });

  final RideCancellationReason reason;
  final RideCancellationInitiator initiator;
  final DateTime requestedAt;

  Map<String, Object> toEventPayload() => {
        'reason_code': reason.code,
        'initiator': initiator.code,
        'requested_at': requestedAt.toUtc().toIso8601String(),
      };
}
