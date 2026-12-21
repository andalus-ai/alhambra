import 'package:alhambra_mobility_ride/alhambra_mobility_ride.dart';
import 'package:test/test.dart';

void main() {
  group('Ride lifecycle', () {
    test('supports the established forward lifecycle', () {
      var ride = const RideLifecycle(status: RideStatus.searching);
      const path = [
        RideStatus.driverAssigned,
        RideStatus.driverArriving,
        RideStatus.driverWaiting,
        RideStatus.pickedUp,
        RideStatus.enRoute,
        RideStatus.arrived,
      ];

      for (final next in path) {
        expect(ride.canTransitionTo(next), isTrue);
        ride = ride.transitionTo(next);
        expect(ride.status, next);
      }
      expect(ride.isTerminal, isTrue);
    });

    test('allows cancellation from an active state and retains its facts', () {
      final cancellation = RideCancellation(
        reason: RideCancellationReason.driverTakingTooLong,
        initiator: RideCancellationInitiator.passenger,
        requestedAt: DateTime.parse('2026-12-18T08:00:00+07:00'),
      );
      final cancelled = const RideLifecycle(status: RideStatus.driverArriving)
          .cancel(cancellation);

      expect(cancelled.status, RideStatus.cancelled);
      expect(cancelled.cancellation, same(cancellation));
      expect(cancelled.isTerminal, isTrue);
    });

    test('rejects skipping, reversing and reopening terminal states', () {
      const searching = RideLifecycle(status: RideStatus.searching);
      expect(searching.canTransitionTo(RideStatus.pickedUp), isFalse);
      expect(
        () => searching.transitionTo(RideStatus.pickedUp),
        throwsStateError,
      );

      const completed = RideLifecycle(status: RideStatus.arrived);
      expect(completed.canTransitionTo(RideStatus.cancelled), isFalse);
      expect(completed.canTransitionTo(RideStatus.searching), isFalse);
      expect(() => completed.cancel(
        RideCancellation(
          reason: RideCancellationReason.other,
          initiator: RideCancellationInitiator.system,
          requestedAt: DateTime.utc(2026),
        ),
      ), throwsStateError);
    });
  });

  group('Cancellation compatibility', () {
    test('preserves stable reason and initiator codes', () {
      expect(
        RideCancellationReason.values.map((value) => value.code),
        [
          'changed_plans',
          'driver_taking_too_long',
          'pickup_location_incorrect',
          'fare_too_high',
          'booked_by_mistake',
          'other',
        ],
      );
      expect(RideCancellationInitiator.passenger.code, 'passenger');
      expect(RideCancellationInitiator.driver.code, 'driver');
      expect(RideCancellationInitiator.system.code, 'system');
    });

    test('preserves event payload keys and UTC timestamp normalization', () {
      final cancellation = RideCancellation(
        reason: RideCancellationReason.driverTakingTooLong,
        initiator: RideCancellationInitiator.passenger,
        requestedAt: DateTime.parse('2026-12-18T08:00:00+07:00'),
      );

      expect(cancellation.toEventPayload(), {
        'reason_code': 'driver_taking_too_long',
        'initiator': 'passenger',
        'requested_at': '2026-12-18T01:00:00.000Z',
      });
    });
  });
}
