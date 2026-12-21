import 'package:ky_money/ky_money.dart';

/// Provider-neutral state of one payment attempt.
enum PaymentStatus {
  created,
  requiresAction,
  processing,
  authorized,
  captured,
  partiallyRefunded,
  refunded,
  voided,
  failed,
  cancelled,
}

/// Immutable payment attempt snapshot. It is not a ledger entry or proof of
/// settlement; authoritative status must come from a trusted host/backend.
final class PaymentAttempt {
  const PaymentAttempt({
    required this.id,
    required this.idempotencyKey,
    required this.amount,
    required this.instrumentId,
    required this.status,
    required this.createdAt,
    this.provider,
    this.providerReference,
    this.failureCode,
  })  : assert(id != ''),
        assert(idempotencyKey != ''),
        assert(instrumentId != '');

  final String id;
  final String idempotencyKey;
  final Money amount;
  final String instrumentId;
  final PaymentStatus status;
  final DateTime createdAt;
  final String? provider;
  final String? providerReference;
  final String? failureCode;

  PaymentAttempt copyWith({
    PaymentStatus? status,
    String? provider,
    String? providerReference,
    String? failureCode,
  }) => PaymentAttempt(
        id: id,
        idempotencyKey: idempotencyKey,
        amount: amount,
        instrumentId: instrumentId,
        status: status ?? this.status,
        createdAt: createdAt,
        provider: provider ?? this.provider,
        providerReference: providerReference ?? this.providerReference,
        failureCode: failureCode ?? this.failureCode,
      );
}
