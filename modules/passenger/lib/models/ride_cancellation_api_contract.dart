import 'ride_cancellation_model.dart';

/// Versioned request sent by an authenticated Passenger host to its ride API.
/// The actor/initiator is deliberately omitted: the server derives it from the
/// authenticated principal and must never trust a client-supplied actor field.
class RideCancellationCommand {
  RideCancellationCommand({
    required this.rideId,
    required this.idempotencyKey,
    required this.reason,
    required this.requestedAt,
  }) {
    if (rideId.trim().isEmpty) throw ArgumentError.value(rideId, 'rideId');
    if (idempotencyKey.trim().isEmpty) {
      throw ArgumentError.value(idempotencyKey, 'idempotencyKey');
    }
  }

  final String rideId;
  final String idempotencyKey;
  final RideCancellationReason reason;
  final DateTime requestedAt;

  Map<String, Object> toJson() => {
        'schema_version': 1,
        'reason_code': reason.code,
        'requested_at': requestedAt.toUtc().toIso8601String(),
      };

  Map<String, String> toHeaders() => {'Idempotency-Key': idempotencyKey};
}

/// A server-authoritative quote. Amount is expressed in minor units (for
/// example, rupiah has no fractional minor unit in the current payment flow).
class CancellationFeeQuote {
  CancellationFeeQuote({
    required this.amountMinor,
    required this.currency,
    required this.expiresAt,
    required this.quoteId,
  }) {
    if (amountMinor < 0) throw ArgumentError.value(amountMinor, 'amountMinor');
    if (!RegExp(r'^[A-Z]{3}$').hasMatch(currency)) {
      throw ArgumentError.value(currency, 'currency');
    }
    if (quoteId.trim().isEmpty) throw ArgumentError.value(quoteId, 'quoteId');
  }

  final int amountMinor;
  final String currency;
  final DateTime expiresAt;
  final String quoteId;

  bool isValidAt(DateTime instant) => instant.isBefore(expiresAt);
}

enum RideCancellationServerStatus { accepted, alreadyCancelled }

class RideCancellationReceipt {
  RideCancellationReceipt({
    required this.cancellationId,
    required this.status,
    required this.recordedAt,
    this.feeQuote,
  }) {
    if (cancellationId.trim().isEmpty) {
      throw ArgumentError.value(cancellationId, 'cancellationId');
    }
  }

  final String cancellationId;
  final RideCancellationServerStatus status;
  final DateTime recordedAt;
  final CancellationFeeQuote? feeQuote;
}

enum RideCancellationFailureCode {
  rideNotCancellable,
  feeQuoteRequired,
  feeQuoteExpired,
  idempotencyConflict,
  unauthorized,
  unavailable,
  unknown,
}

/// Sanitized application failure. Never surface raw transport/server messages.
class RideCancellationFailure implements Exception {
  const RideCancellationFailure(this.code);
  final RideCancellationFailureCode code;
}

/// Host-owned adapter boundary. Implementations must use authenticated host
/// credentials, preserve the idempotency key across retries, and map server
/// errors to stable failure codes.
abstract interface class RideCancellationGateway {
  Future<RideCancellationReceipt> cancel(RideCancellationCommand command);
}
