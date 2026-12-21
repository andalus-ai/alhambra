import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/wallet_model.dart';
import '../repositories/payment_gateway_repository.dart';
import '../repositories/payment_method_repository.dart';
import '../repositories/wallet_repository.dart';

/// Wallet demo storage is independent from saved payment-method storage.
final walletRepositoryProvider = Provider<WalletRepository>((ref) => InMemoryWalletRepository());

/// Host-selected implementation of Payment Core's repository port.
final paymentMethodRepositoryProvider = Provider<PaymentMethodRepository>(
  (ref) => PassengerLocalPaymentMethodRepository(),
);

/// Real Stripe integration (see the class doc comment for the one backend
/// endpoint it needs to actually process a charge).
final paymentGatewayRepositoryProvider = Provider<PaymentGatewayRepository>((ref) => StripePaymentGatewayRepository());

/// Manages the passenger's saved payment methods (2.15). The initial list
/// mirrors the repository's seed data so the UI has something to render
/// immediately; [_loadPersisted] then quietly swaps in whatever was
/// actually persisted (added cards, removed methods) once it resolves.
class PaymentMethodsNotifier extends StateNotifier<List<PaymentMethod>> {
  final PaymentMethodRepository _repository;

  PaymentMethodsNotifier(this._repository)
      : super(const [
          PaymentMethod(id: 'cash', label: 'Cash', subtitle: 'Pay driver directly', type: PaymentMethodType.cash, isDefault: true),
          PaymentMethod(id: 'card', label: 'Visa •• 4821', subtitle: 'Expires 08/28', type: PaymentMethodType.card),
          PaymentMethod(id: 'wallet', label: 'Wallet', subtitle: 'In-app balance', type: PaymentMethodType.wallet),
          PaymentMethod(id: 'qr', label: 'QRIS', subtitle: 'Scan to pay', type: PaymentMethodType.qr),
          PaymentMethod(id: 'corporate', label: 'Corporate account', subtitle: 'Acme Inc.', type: PaymentMethodType.corporate),
        ]) {
    _loadPersisted();
  }

  Future<void> _loadPersisted() async {
    final methods = await _repository.fetchPaymentMethods();
    if (mounted) state = methods;
  }

  /// Demo-only compatibility path. The raw number is reduced to last-four
  /// metadata before persistence; it is never passed to a provider or stored.
  /// Production enrollment must use a provider-hosted tokenization flow.
  Future<void> addCard(String cardNumber, String expiry, String label) async {
    final lastFour = cardNumber.length >= 4
        ? cardNumber.substring(cardNumber.length - 4)
        : cardNumber;
    final method = PaymentMethod(
      id: 'card_${DateTime.now().microsecondsSinceEpoch}',
      label: label.isEmpty ? 'Card •• $lastFour' : label,
      subtitle: 'Expires $expiry',
      type: PaymentMethodType.card,
    );
    await _repository.savePaymentMethod(method);
    state = await _repository.fetchPaymentMethods();
  }

  Future<void> removeMethod(String id) async {
    await _repository.removePaymentMethod(id);
    state = await _repository.fetchPaymentMethods();
  }
}

final paymentMethodsProvider = StateNotifierProvider<PaymentMethodsNotifier, List<PaymentMethod>>((ref) {
  return PaymentMethodsNotifier(ref.watch(paymentMethodRepositoryProvider));
});

/// Manages wallet balance, top-ups, and transaction history (2.15). Same
/// "instant seed, then reconcile with persisted state" pattern as above.
class WalletNotifier extends StateNotifier<WalletState> {
  final WalletRepository _repository;

  WalletNotifier(this._repository)
      : super(WalletState(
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
        )) {
    _loadPersisted();
  }

  Future<void> _loadPersisted() async {
    final wallet = await _repository.fetchWallet();
    if (mounted) state = wallet;
  }

  Future<void> topUp(double amount) async {
    state = await _repository.topUp(amount);
  }

  Future<void> toggleAutoTopUp(bool value) async {
    state = await _repository.toggleAutoTopUp(value);
  }

  void setAutoTopUpThreshold(double value) => state = state.copyWith(autoTopUpThreshold: value);
}

final walletProvider = StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  return WalletNotifier(ref.watch(walletRepositoryProvider));
});
