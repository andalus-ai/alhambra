import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/models/ride_cancellation_model.dart';

void main() {
  group('Ride cancellation contract', () {
    test('reason and initiator expose stable locale-neutral codes', () {
      expect(RideCancellationReason.values.map((value) => value.code), [
        'changed_plans',
        'driver_taking_too_long',
        'pickup_location_incorrect',
        'fare_too_high',
        'booked_by_mistake',
        'other',
      ]);
      expect(RideCancellationInitiator.passenger.code, 'passenger');
      expect(RideCancellationInitiator.driver.code, 'driver');
      expect(RideCancellationInitiator.system.code, 'system');
    });

    test('event payload contains stable codes and normalized UTC timestamp', () {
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
