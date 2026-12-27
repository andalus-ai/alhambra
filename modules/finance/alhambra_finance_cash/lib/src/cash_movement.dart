import 'package:ky_money/ky_money.dart';

import 'cash_scope.dart';

enum CashMovementKind { openingBalance, receipt, disbursement, transfer, adjustment }

enum CashAdjustmentDirection { increase, decrease }

/// Stable identity of the external fact that caused a cash movement.
final class CashSourceReference {
  CashSourceReference({
    required this.system,
    required this.type,
    required this.id,
    required this.version,
  }) {
    _required(system, 'system');
    _required(type, 'type');
    _required(id, 'id');
    if (version < 1) {
      throw ArgumentError.value(version, 'version', 'Must be positive.');
    }
  }

  final String system;
  final String type;
  final String id;
  final int version;

  @override
  bool operator ==(Object other) =>
      other is CashSourceReference &&
      other.system == system &&
      other.type == type &&
      other.id == id &&
      other.version == version;

  @override
  int get hashCode => Object.hash(system, type, id, version);
}

/// Immutable positive-amount cash movement.
///
/// Direction is represented by from/to account identity, never by a negative
/// amount. Transfers are one logical movement and must be persisted atomically
/// across both accounts by the repository transaction.
final class CashMovement {
  CashMovement({
    required this.movementId,
    required this.scope,
    required this.kind,
    required this.amount,
    this.fromAccountId,
    this.toAccountId,
    this.adjustmentDirection,
    required this.source,
    required this.idempotencyKey,
    required this.actorId,
    required this.reason,
    required DateTime occurredAt,
    required DateTime recordedAt,
  }) : occurredAt = occurredAt.toUtc(),
       recordedAt = recordedAt.toUtc() {
    _required(movementId, 'movementId');
    _required(idempotencyKey, 'idempotencyKey');
    _required(actorId, 'actorId');
    _required(reason, 'reason');
    if (amount.coefficient <= BigInt.zero) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive.');
    }
    if (this.recordedAt.isBefore(this.occurredAt)) {
      throw ArgumentError('recordedAt cannot precede occurredAt.');
    }
    final hasFrom = fromAccountId != null;
    final hasTo = toAccountId != null;
    if (fromAccountId != null) _required(fromAccountId!, 'fromAccountId');
    if (toAccountId != null) _required(toAccountId!, 'toAccountId');
    switch (kind) {
      case CashMovementKind.openingBalance:
        if (hasFrom || !hasTo || adjustmentDirection != null) {
          throw ArgumentError('Opening balance requires only toAccountId.');
        }
        break;
      case CashMovementKind.receipt:
        if (hasFrom || !hasTo || adjustmentDirection != null) {
          throw ArgumentError('Receipt requires only toAccountId.');
        }
        break;
      case CashMovementKind.disbursement:
        if (!hasFrom || hasTo || adjustmentDirection != null) {
          throw ArgumentError('Disbursement requires only fromAccountId.');
        }
        break;
      case CashMovementKind.transfer:
        if (!hasFrom ||
            !hasTo ||
            fromAccountId == toAccountId ||
            adjustmentDirection != null) {
          throw ArgumentError('Transfer requires two distinct accounts.');
        }
        break;
      case CashMovementKind.adjustment:
        if (hasFrom == hasTo || adjustmentDirection == null) {
          throw ArgumentError(
            'Adjustment requires exactly one account and a direction.',
          );
        }
        if ((adjustmentDirection == CashAdjustmentDirection.increase) !=
            hasTo) {
          throw ArgumentError(
            'Adjustment direction must agree with its account side.',
          );
        }
        break;
    }
  }

  static const int schemaVersion = 1;

  final String movementId;
  final CashScope scope;
  final CashMovementKind kind;
  final Money amount;
  final String? fromAccountId;
  final String? toAccountId;
  final CashAdjustmentDirection? adjustmentDirection;
  final CashSourceReference source;
  final String idempotencyKey;
  final String actorId;
  final String reason;
  final DateTime occurredAt;
  final DateTime recordedAt;

  Set<String> get affectedAccountIds => Set.unmodifiable({
    if (fromAccountId != null) fromAccountId!,
    if (toAccountId != null) toAccountId!,
  });
}

void _required(String value, String field) {
  if (value.trim().isEmpty) {
    throw ArgumentError.value(value, field, 'Must not be blank.');
  }
}
