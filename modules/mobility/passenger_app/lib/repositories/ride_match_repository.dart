import 'dart:async';
import '../models/driver_model.dart';
import '../models/ride_cancellation_model.dart';

/// Abstracts "find me a driver and track the trip" away from the UI layer.
/// [InMemoryRideMatchRepository] simulates dispatch with timers and emits
/// updates on a stream, the same shape a real WebSocket/Firebase listener
/// would use — swapping in a real implementation means the UI code in
/// `driver_matching_provider.dart` doesn't change at all.
abstract class RideMatchRepository {
  /// Starts a new search and returns a stream of state updates from
  /// "searching" through to "arrived" (or "cancelled").
  Stream<RideMatchState> startSearch();

  /// Signals that the passenger has been physically picked up, continuing
  /// the same stream through to "arrived".
  void confirmPickup();

  /// Cancels the in-progress search or trip with a stable reason contract.
  void cancelRide(RideCancellation cancellation);

  /// Compatibility entry point for older search-only callers.
  void cancelSearch();

  void dispose();
}

/// Mirrors the state previously defined directly in the provider; kept here
/// since it's the shape the repository's stream emits.
class RideMatchState {
  final RideStatus status;
  final DriverModel? driver;
  final double searchProgress;
  final double driverArrivalProgress;
  final double tripProgress;
  final RideCancellation? cancellation;

  const RideMatchState({
    this.status = RideStatus.searching,
    this.driver,
    this.searchProgress = 0,
    this.driverArrivalProgress = 0,
    this.tripProgress = 0,
    this.cancellation,
  });

  RideMatchState copyWith({
    RideStatus? status,
    DriverModel? driver,
    double? searchProgress,
    double? driverArrivalProgress,
    double? tripProgress,
    RideCancellation? cancellation,
  }) {
    return RideMatchState(
      status: status ?? this.status,
      driver: driver ?? this.driver,
      searchProgress: searchProgress ?? this.searchProgress,
      driverArrivalProgress: driverArrivalProgress ?? this.driverArrivalProgress,
      tripProgress: tripProgress ?? this.tripProgress,
      cancellation: cancellation ?? this.cancellation,
    );
  }
}

class InMemoryRideMatchRepository implements RideMatchRepository {
  StreamController<RideMatchState>? _controller;
  Timer? _ticker;
  RideMatchState _state = const RideMatchState();

  void _emit(RideMatchState next) {
    _state = next;
    _controller?.add(_state);
  }

  @override
  Stream<RideMatchState> startSearch() {
    _controller?.close();
    _controller = StreamController<RideMatchState>.broadcast();
    _state = const RideMatchState(status: RideStatus.searching);
    _controller!.add(_state);

    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 150), (t) {
      final next = (_state.searchProgress + 0.04).clamp(0.0, 1.0);
      _emit(_state.copyWith(searchProgress: next));
      if (next >= 1.0) {
        t.cancel();
        _assignDriver();
      }
    });

    return _controller!.stream;
  }

  void _assignDriver() {
    const driver = DriverModel(
      id: 'drv_001',
      name: 'Andi Saputra',
      rating: 4.92,
      totalTrips: 3421,
      vehicleModel: 'Toyota Avanza',
      vehicleColor: 'Silver',
      plateNumber: 'D 1234 XYZ',
      photoInitials: 'AS',
      etaMinutes: 4,
    );
    _emit(_state.copyWith(status: RideStatus.driverAssigned, driver: driver));

    Future.delayed(const Duration(milliseconds: 600), () {
      if (_controller == null || _controller!.isClosed || _state.status == RideStatus.cancelled) return;
      _emit(_state.copyWith(status: RideStatus.driverArriving));
      _ticker = Timer.periodic(const Duration(milliseconds: 200), (t) {
        final next = (_state.driverArrivalProgress + 0.05).clamp(0.0, 1.0);
        _emit(_state.copyWith(driverArrivalProgress: next));
        if (next >= 1.0) {
          t.cancel();
          _emit(_state.copyWith(status: RideStatus.driverWaiting));
        }
      });
    });
  }

  @override
  void confirmPickup() {
    _emit(_state.copyWith(status: RideStatus.pickedUp));
    Future.delayed(const Duration(milliseconds: 400), () {
      if (_controller == null || _controller!.isClosed || _state.status == RideStatus.cancelled) return;
      _emit(_state.copyWith(status: RideStatus.enRoute));
      _ticker?.cancel();
      _ticker = Timer.periodic(const Duration(milliseconds: 250), (t) {
        final next = (_state.tripProgress + 0.03).clamp(0.0, 1.0);
        _emit(_state.copyWith(tripProgress: next));
        if (next >= 1.0) {
          t.cancel();
          _emit(_state.copyWith(status: RideStatus.arrived));
        }
      });
    });
  }

  @override
  void cancelRide(RideCancellation cancellation) {
    if (_state.status == RideStatus.cancelled || _state.status == RideStatus.arrived) return;
    _ticker?.cancel();
    _emit(_state.copyWith(status: RideStatus.cancelled, cancellation: cancellation));
  }

  @override
  void cancelSearch() => cancelRide(RideCancellation(
        reason: RideCancellationReason.other,
        initiator: RideCancellationInitiator.passenger,
        requestedAt: DateTime.now().toUtc(),
      ));

  @override
  void dispose() {
    _ticker?.cancel();
    _controller?.close();
    _controller = null;
  }
}
