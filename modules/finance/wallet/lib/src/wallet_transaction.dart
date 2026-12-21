import 'package:ky_money/ky_money.dart';

/// The financial meaning of a posted wallet transaction.
enum WalletTransactionKind {
  topUp,
  purchase,
  refund,
  cashback,
  reward,
  adjustment,
}

/// Immutable posted wallet movement.
///
/// [amount] is signed: positive values credit the wallet and negative values
/// debit it. Currency and precision are provided by the canonical Finance
/// Money type; floating-point values are deliberately not accepted.
final class WalletTransaction {
  const WalletTransaction({
    required this.id,
    required this.amount,
    required this.kind,
    required this.occurredAt,
    this.reference,
    this.description,
  });

  final String id;
  final Money amount;
  final WalletTransactionKind kind;
  final DateTime occurredAt;
  final String? reference;
  final String? description;

  bool get isCredit => amount.coefficient > BigInt.zero;
  bool get isDebit => amount.coefficient < BigInt.zero;
}
