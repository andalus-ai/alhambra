import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/models/ride_cancellation_api_contract.dart';
import 'package:passenger_app/models/ride_cancellation_model.dart';

void main() {
  group('Ride cancellation API contract', () {
    test('serializes a versioned locale-neutral command and idempotency header', () {
      final command = RideCancellationCommand(
        rideId: 'ride_123',
        idempotencyKey: 'cancel-ride_123-attempt-1',
        reason: RideCancellationReason.driverTakingTooLong,
        requestedAt: DateTime.parse('2026-12-18T08:00:00+07:00'),
      );

      expect(command.toJson(), {
        'schema_version': 1,
        'reason_code': 'driver_taking_too_long',
        'requested_at': '2026-12-18T01:00:00.000Z',
      });
      expect(command.toHeaders(), {
        'Idempotency-Key': 'cancel-ride_123-attempt-1',
      });
      expect(command.toJson().containsKey('initiator'), isFalse);
    });

    test('rejects missing resource and idempotency identity', () {
      expect(
        () => RideCancellationCommand(
          rideId: ' ',
          idempotencyKey: 'key',
          reason: RideCancellationReason.other,
          requestedAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
      expect(
        () => RideCancellationCommand(
          rideId: 'ride_123',
          idempotencyKey: ' ',
          reason: RideCancellationReason.other,
          requestedAt: DateTime.utc(2026),
        ),
        throwsArgumentError,
      );
    });

    test('fee quote validates money representation and expiry', () {
      final quote = CancellationFeeQuote(
        amountMinor: 15000,
        currency: 'IDR',
        expiresAt: DateTime.utc(2026, 12, 20, 10),
        quoteId: 'quote_456',
      );
      expect(quote.isValidAt(DateTime.utc(2026, 12, 20, 9)), isTrue);
      expect(quote.isValidAt(DateTime.utc(2026, 12, 20, 10)), isFalse);
      expect(
        () => CancellationFeeQuote(
          amountMinor: -1,
          currency: 'IDR',
          expiresAt: DateTime.utc(2026, 12, 20),
          quoteId: 'quote_456',
        ),
        throwsArgumentError,
      );
      expect(
        () => CancellationFeeQuote(
          amountMinor: 1,
          currency: 'idr',
          expiresAt: DateTime.utc(2026, 12, 20),
          quoteId: 'quote_456',
        ),
        throwsArgumentError,
      );
    });

    test('receipt accepts server identity and optional fee quote', () {
      final receipt = RideCancellationReceipt(
        cancellationId: 'cancel_789',
        status: RideCancellationServerStatus.accepted,
        recordedAt: DateTime.utc(2026, 12, 20),
      );
      expect(receipt.cancellationId, 'cancel_789');
      expect(receipt.status, RideCancellationServerStatus.accepted);
      expect(receipt.feeQuote, isNull);
      expect(
        () => RideCancellationReceipt(
          cancellationId: ' ',
          status: RideCancellationServerStatus.accepted,
          recordedAt: DateTime.utc(2026, 12, 20),
        ),
        throwsArgumentError,
      );
    });

    test('failure codes are stable and do not contain server text', () {
      const failure = RideCancellationFailure(
        RideCancellationFailureCode.idempotencyConflict,
      );
      expect(failure.code, RideCancellationFailureCode.idempotencyConflict);
    });
  });
}
