import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../accounting_core/adapters/posted_ledger_transaction_adapter.dart';
import '../../models/ledger_trx.dart';
import '../accounting_core_provider.dart';
import '../../trx_dummy.dart';

class LedgerNotifier extends StateNotifier<List<LedgerTransaction>> {
  LedgerNotifier() : super(trx_dummy);

  void addTransaction(LedgerTransaction transaction) {
    state = [...state, transaction];
  }

  void updateTransaction(LedgerTransaction transaction) {
    state = state.map((t) => t.id == transaction.id ? transaction : t).toList();
  }

  void deleteTransaction(String id) {
    state = state.where((t) => t.id != id).toList();
  }

  double getTotalDebit() {
    return state
        .where((transaction) => transaction.type == TransactionType.debit)
        .fold(0, (sum, transaction) => sum + transaction.amount);
  }

  double getTotalCredit() {
    return state
        .where((transaction) => transaction.type == TransactionType.credit)
        .fold(0, (sum, transaction) => sum + transaction.amount);
  }

  double getNetBalance() {
    return getTotalDebit() - getTotalCredit();
  }

  List<String> getUniqueAccounts() {
    final accounts = <String>{};
    for (final transaction in state) {
      accounts.add(transaction.account);
    }
    return accounts.toList()..sort();
  }

  List<String> getUniqueCategories() {
    final categories = <String>{};
    for (final transaction in state) {
      categories.add(transaction.category);
    }
    return categories.toList()..sort();
  }
}

final ledgerProvider =
    StateNotifierProvider<LedgerNotifier, List<LedgerTransaction>>((ref) {
      return LedgerNotifier();
    });

/// Projects posted journals into the legacy transaction read model.
/// Consumers must also check [postedLedgerHydrationStatusProvider] before
/// presenting authoritative values. Do not use [combinedLedgerProvider],
/// which also includes demo and manually entered in-memory transactions.
final postedLedgerTransactionsProvider =
    Provider<List<LedgerTransaction>>((ref) {
  final chartOfAccounts = ref.watch(accountingChartProvider);
  final postedTransactions = ref
      .watch(postedLedgerProvider)
      .expand((posting) => posting.toLedgerTransactions(chartOfAccounts))
      .toList();

  return postedTransactions
    ..sort((a, b) {
      final dateCompare = b.date.compareTo(a.date);
      if (dateCompare != 0) {
        return dateCompare;
      }
      return b.id.compareTo(a.id);
    });
});

/// Legacy/demo composition retained temporarily for migration compatibility.
/// Do not use this provider for authoritative GL, trial-balance, or statements.
final combinedLedgerProvider = Provider<List<LedgerTransaction>>((ref) {
  final manualTransactions = ref.watch(ledgerProvider);
  final postedTransactions = ref.watch(postedLedgerTransactionsProvider);

  return [...manualTransactions, ...postedTransactions]..sort((a, b) {
    final dateCompare = b.date.compareTo(a.date);
    if (dateCompare != 0) {
      return dateCompare;
    }
    return b.id.compareTo(a.id);
  });
});
