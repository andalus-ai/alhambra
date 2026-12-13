import 'dart:async';
import '../core/storage/local_store.dart';
import '../models/wallet_model.dart';

const _walletKey = 'wallet_state';
const _paymentMethodsKey = 'wallet_payment_methods';

/// Abstracts wallet balance/transactions/payment-methods away from the UI.
/// A real implementation would call a payments backend (Stripe, Midtrans,
/// etc); [InMemoryWalletRepository] simulates it with artificial delay, but
/// unlike a purely in-memory version, it persists via [LocalStore] so
/// balance/transactions/cards survive an app restart.
abstract class WalletRepository {
  Future<WalletState> fetchWallet();
  Future<WalletState> topUp(double amount);
  Future<WalletState> toggleAutoTopUp(bool enabled);

  Future<List<PaymentMethod>> fetchPaymentMethods();
  Future<List<PaymentMethod>> addCard(String cardNumber, String expiry, String label);
  Future<List<PaymentMethod>> removeMethod(String id);
}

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

  List<PaymentMethod> _methods = const [
    PaymentMethod(id: 'cash', label: 'Cash', subtitle: 'Pay driver directly', type: PaymentMethodType.cash, isDefault: true),
    PaymentMethod(id: 'card', label: 'Visa •• 4821', subtitle: 'Expires 08/28', type: PaymentMethodType.card),
    PaymentMethod(id: 'wallet', label: 'Wallet', subtitle: 'In-app balance', type: PaymentMethodType.wallet),
    PaymentMethod(id: 'qr', label: 'QRIS', subtitle: 'Scan to pay', type: PaymentMethodType.qr),
    PaymentMethod(id: 'corporate', label: 'Corporate account', subtitle: 'Acme Inc.', type: PaymentMethodType.corporate),
  ];

  bool _loaded = false;

  /// Loads any persisted wallet/payment-method state exactly once, lazily,
  /// the first time any public method is called — avoids making the
  /// constructor async while still restoring prior state before use.
  Future<void> _ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    final savedWallet = await LocalStore.getJson(_walletKey);
    if (savedWallet != null) {
      try {
        _wallet = WalletState.fromJson(savedWallet);
      } catch (_) {/* keep defaults on corrupt data */}
    }
    final savedMethods = await LocalStore.getJson(_paymentMethodsKey);
    if (savedMethods != null) {
      try {
        _methods = (savedMethods['methods'] as List)
            .map((m) => PaymentMethod.fromJson(m as Map<String, dynamic>))
            .toList();
      } catch (_) {/* keep defaults on corrupt data */}
    }
  }

  Future<void> _persistWallet() => LocalStore.setJson(_walletKey, _wallet.toJson());

  Future<void> _persistMethods() =>
      LocalStore.setJson(_paymentMethodsKey, {'methods': _methods.map((m) => m.toJson()).toList()});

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

  @override
  Future<List<PaymentMethod>> fetchPaymentMethods() async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 200));
    return List.unmodifiable(_methods);
  }

  @override
  Future<List<PaymentMethod>> addCard(String cardNumber, String expiry, String label) async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 400));
    final last4 = cardNumber.length >= 4 ? cardNumber.substring(cardNumber.length - 4) : cardNumber;
    _methods = [
      ..._methods,
      PaymentMethod(
        id: 'card_${_methods.length}_${DateTime.now().millisecondsSinceEpoch}',
        label: label.isEmpty ? 'Card •• $last4' : label,
        subtitle: 'Expires $expiry',
        type: PaymentMethodType.card,
      ),
    ];
    await _persistMethods();
    return _methods;
  }

  @override
  Future<List<PaymentMethod>> removeMethod(String id) async {
    await _ensureLoaded();
    await Future.delayed(const Duration(milliseconds: 200));
    _methods = _methods.where((m) => m.id != id).toList();
    await _persistMethods();
    return _methods;
  }
}
