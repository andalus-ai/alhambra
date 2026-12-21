import 'package:ky_money/ky_money.dart';

import 'wallet_transaction.dart';

/// Read-model snapshot for a wallet account.
///
/// This is not a mutable ledger or an authority to post funds. A trusted
/// Finance application service/backend owns authorization, idempotency,
/// balance calculation, posting and durable transaction history.
final class WalletAccountSnapshot {
  WalletAccountSnapshot({
    required this.accountId,
    required this.ownerId,
    required this.balance,
    required this.asOf,
    Iterable<WalletTransaction> recentTransactions = const [],
  }) : recentTransactions = List.unmodifiable(recentTransactions) {
    if (accountId.trim().isEmpty) {
      throw ArgumentError.value(accountId, 'accountId', 'Must not be blank.');
    }
    if (ownerId.trim().isEmpty) {
      throw ArgumentError.value(ownerId, 'ownerId', 'Must not be blank.');
    }
    if (balance.coefficient < BigInt.zero) {
      throw ArgumentError.value(balance, 'balance', 'Must not be negative.');
    }
    for (final transaction in this.recentTransactions) {
      if (transaction.amount.currency != balance.currency) {
        throw ArgumentError('Wallet transaction currency must match balance.');
      }
    }
  }

  final String accountId;
  final String ownerId;
  final Money balance;
  final DateTime asOf;
  final List<WalletTransaction> recentTransactions;
}
