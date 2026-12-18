import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/models/ride_cancellation_model.dart';
import 'package:passenger_app/repositories/ride_match_repository.dart';

void main() {
  group('In-memory ride cancellation', () {
    test('records cancellation and stops the active ride', () async {
      final repository = InMemoryRideMatchRepository();
      final updates = <RideMatchState>[];
      final stream = repository.startSearch();
      final subscription = stream.listen(updates.add);
      final cancellation = RideCancellation(
        reason: RideCancellationReason.changedPlans,
        initiator: RideCancellationInitiator.passenger,
        requestedAt: DateTime.utc(2026, 12, 18),
      );

      repository.cancelRide(cancellation);
      await Future<void>.delayed(Duration.zero);

      expect(updates.last.status, RideStatus.cancelled);
      expect(updates.last.cancellation?.reason, RideCancellationReason.changedPlans);
      expect(updates.last.cancellation?.initiator, RideCancellationInitiator.passenger);

      repository.cancelRide(RideCancellation(
        reason: RideCancellationReason.other,
        initiator: RideCancellationInitiator.passenger,
        requestedAt: DateTime.utc(2026, 12, 19),
      ));
      await Future<void>.delayed(Duration.zero);
      expect(updates.last.cancellation?.reason, RideCancellationReason.changedPlans);

      await subscription.cancel();
      repository.dispose();
    });

    test('delayed pickup transition cannot overwrite a cancellation', () async {
      final repository = InMemoryRideMatchRepository();
      final updates = <RideMatchState>[];
      final subscription = repository.startSearch().listen(updates.add);
      repository.confirmPickup();
      repository.cancelRide(RideCancellation(
        reason: RideCancellationReason.other,
        initiator: RideCancellationInitiator.passenger,
        requestedAt: DateTime.utc(2026, 12, 18),
      ));

      await Future<void>.delayed(const Duration(milliseconds: 450));

      expect(updates.last.status, RideStatus.cancelled);
      await subscription.cancel();
      repository.dispose();
    });
  });
}
