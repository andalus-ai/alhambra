/// Stable, locale-neutral reasons for cancelling a ride.
///
/// The string codes are a compatibility contract. Do not rename or localize
/// them; presentation layers resolve labels in their own localization catalog.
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

/// The actor category that initiated a ride cancellation.
enum RideCancellationInitiator {
  passenger('passenger'),
  driver('driver'),
  system('system');

  const RideCancellationInitiator(this.code);

  final String code;
}

/// Cancellation facts supplied by a trusted application/backend boundary.
///
/// This value is not an authoritative audit record: IDs, tenant/actor identity,
/// authorization and server timestamps must be assigned by trusted services.
class RideCancellation {
  const RideCancellation({
    required this.reason,
    required this.initiator,
    required this.requestedAt,
  });

  final RideCancellationReason reason;
  final RideCancellationInitiator initiator;
  final DateTime requestedAt;

  /// Stable event payload retained for existing Passenger integrations.
  Map<String, Object> toEventPayload() => {
        'reason_code': reason.code,
        'initiator': initiator.code,
        'requested_at': requestedAt.toUtc().toIso8601String(),
      };
}
