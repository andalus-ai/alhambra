import 'dart:async';

import '../core/storage/local_store.dart';
import '../models/wallet_model.dart';

const _walletKey = 'wallet_state';

/// Wallet-only repository boundary. Payment-method persistence is owned by
/// the separate Payment capability through PaymentMethodRepository.
abstract class WalletRepository {
  Future<WalletState> fetchWallet();
  Future<WalletState> topUp(double amount);
  Future<WalletState> toggleAutoTopUp(bool enabled);
}

/// Local demo adapter for Passenger wallet presentation.
///
/// This remains non-authoritative demo state. It must not be treated as a
/// Finance wallet ledger or a production stored-value balance.
class InMemoryWalletRepository implements WalletRepository {
  WalletState _wallet = WalletState(
    balance: 245000,
    transactions: [
      WalletTransaction(
        id: 't1',
        label: 'Top up via bank transfer',
        amount: 200000,
        date: DateTime.now().subtract(const Duration(days: 1)),
        type: WalletTransactionType.topUp,
      ),
      WalletTransaction(
        id: 't2',
        label: 'Ride charge · Economy',
        amount: -32000,
        date: DateTime.now().subtract(const Duration(days: 2)),
        type: WalletTransactionType.rideCharge,
      ),
      WalletTransaction(
        id: 't3',
        label: 'Cashback reward',
        amount: 7500,
        date: DateTime.now().subtract(const Duration(days: 3)),
        type: WalletTransactionType.cashback,
      ),
      WalletTransaction(
        id: 't4',
        label: 'Referral bonus',
        amount: 25000,
        date: DateTime.now().subtract(const Duration(days: 6)),
        type: WalletTransactionType.reward,
      ),
    ],
  );

  bool _loaded = false;

  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final savedWallet = await LocalStore.getJson(_walletKey);
    if (savedWallet != null) {
      try {
        _wallet = WalletState.fromJson(savedWallet);
      } catch (_) {
        // Keep demo defaults when legacy demo data is corrupt.
      }
    }
  }

  Future<void> _persistWallet() =>
      LocalStore.setJson(_walletKey, _wallet.toJson());

  @override
  Future<WalletState> fetchWallet() async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 200));
    return _wallet;
  }

  @override
  Future<WalletState> topUp(double amount) async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 400));
    _wallet = _wallet.copyWith(
      balance: _wallet.balance + amount,
      transactions: [
        WalletTransaction(
          id: 't${_wallet.transactions.length}_${DateTime.now().millisecondsSinceEpoch}',
          label: 'Top up',
          amount: amount,
          date: DateTime.now(),
          type: WalletTransactionType.topUp,
        ),
        ..._wallet.transactions,
      ],
    );
    await _persistWallet();
    return _wallet;
  }

  @override
  Future<WalletState> toggleAutoTopUp(bool enabled) async {
    await _ensureLoaded();
    _wallet = _wallet.copyWith(autoTopUpEnabled: enabled);
    await _persistWallet();
    return _wallet;
  }
}
