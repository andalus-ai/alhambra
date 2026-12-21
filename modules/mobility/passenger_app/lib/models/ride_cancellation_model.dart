/// Backward-compatible Passenger import for the canonical Ride capability.
///
/// Keep this facade until downstream Passenger consumers have migrated to
/// package:alhambra_mobility_ride directly.
export 'package:alhambra_mobility_ride/alhambra_mobility_ride.dart'
    show RideCancellation, RideCancellationInitiator, RideCancellationReason;
