import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ride_cancellation_model.dart';
import '../repositories/ride_match_repository.dart';

export '../repositories/ride_match_repository.dart' show RideMatchState;

/// The repository is its own provider so a real dispatch/WebSocket backend
/// can be swapped in later without touching [RideMatchNotifier] or any
/// screen that watches [rideMatchProvider].
final rideMatchRepositoryProvider = Provider.autoDispose<RideMatchRepository>((ref) {
  final repo = InMemoryRideMatchRepository();
  ref.onDispose(repo.dispose);
  return repo;
});

/// Thin orchestrator: subscribes to the repository's stream and republishes
/// it as Riverpod state, plus exposes the pickup/cancel/restart actions the
/// UI needs (2.9 Driver Matching Experience / 2.10 Ride Monitoring).
class RideMatchNotifier extends StateNotifier<RideMatchState> {
  final RideMatchRepository _repository;

  RideMatchNotifier(this._repository) : super(const RideMatchState()) {
    _subscribe();
  }

  void _subscribe() {
    _repository.startSearch().listen((next) {
      if (mounted) state = next;
    });
  }

  void confirmPickup() => _repository.confirmPickup();

  void cancelRide(RideCancellationReason reason) => _repository.cancelRide(
        RideCancellation(
          reason: reason,
          initiator: RideCancellationInitiator.passenger,
          requestedAt: DateTime.now().toUtc(),
        ),
      );

  void cancelSearch() => _repository.cancelSearch();

  void restart() => _subscribe();
}

final rideMatchProvider = StateNotifierProvider.autoDispose<RideMatchNotifier, RideMatchState>((ref) {
  return RideMatchNotifier(ref.watch(rideMatchRepositoryProvider));
});
