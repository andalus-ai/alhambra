import 'ride_cancellation.dart';

/// Ride lifecycle states retained from the original Passenger contract.
///
/// Keep enum identifiers and order stable while persisted/serialized consumers
/// are being audited. UI labels belong to host localization, not this package.
enum RideStatus {
  searching,
  driverAssigned,
  driverArriving,
  driverWaiting,
  pickedUp,
  enRoute,
  arrived,
  cancelled,
}

/// Immutable lifecycle facts and transition policy for one ride.
///
/// This is a domain policy object, not a persistence model or server aggregate.
/// A backend remains authoritative for concurrency, actor authorization and
/// durable event history.
class RideLifecycle {
  const RideLifecycle({
    required this.status,
    this.cancellation,
  });

  final RideStatus status;
  final RideCancellation? cancellation;

  bool get isTerminal =>
      status == RideStatus.arrived || status == RideStatus.cancelled;

  /// Returns whether [next] is a valid forward lifecycle transition.
  ///
  /// Cancellation is allowed from any non-terminal state. A completed or
  /// cancelled ride cannot be reopened; a new booking creates a new ride.
  bool canTransitionTo(RideStatus next) {
    if (isTerminal) return false;
    if (next == RideStatus.cancelled) return true;

    return switch (status) {
      RideStatus.searching => next == RideStatus.driverAssigned,
      RideStatus.driverAssigned => next == RideStatus.driverArriving,
      RideStatus.driverArriving => next == RideStatus.driverWaiting,
      RideStatus.driverWaiting => next == RideStatus.pickedUp,
      RideStatus.pickedUp => next == RideStatus.enRoute,
      RideStatus.enRoute => next == RideStatus.arrived,
      RideStatus.arrived || RideStatus.cancelled => false,
    };
  }

  /// Applies a valid forward transition or throws [StateError].
  ///
  /// Use [cancel] to enter the cancelled state so cancellation facts cannot
  /// be silently omitted.
  RideLifecycle transitionTo(RideStatus next) {
    if (next == RideStatus.cancelled || !canTransitionTo(next)) {
      throw StateError('Invalid ride transition: $status -> $next.');
    }
    return RideLifecycle(status: next);
  }

  /// Applies cancellation without inventing an authoritative ride ID or actor.
  RideLifecycle cancel(RideCancellation reason) {
    if (isTerminal) {
      throw StateError('A terminal ride cannot be cancelled.');
    }
    return RideLifecycle(
      status: RideStatus.cancelled,
      cancellation: reason,
    );
  }
}
