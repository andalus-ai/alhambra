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

/// Unconfigured demo adapter. It must not be treated as a production provider.
final paymentGatewayRepositoryProvider = Provider<PaymentGatewayRepository>((ref) => StripePaymentGatewayRepository());

/// Manages Passenger's Payment Core method metadata through an injected
/// repository port. The host owns provider composition and UI state.
class PaymentMethodsNotifier extends StateNotifier<List<PaymentMethod>> {
  final PaymentMethodRepository _repository;

  Object? _loadError;

  PaymentMethodsNotifier(this._repository) : super(const []) {
    _loadPersisted();
  }

  String? get loadError => _loadError?.toString();

  Future<void> _loadPersisted() async {
    try {
      final methods = await _repository.fetchPaymentMethods();
      if (mounted) state = methods;
    } catch (error) {
      _loadError = error;
    }
  }

  /// Demo metadata entry only; accepts four display digits, never a full PAN.
  /// Production enrollment must use a provider-hosted tokenization flow.
  Future<void> addCard(String lastFour, String label) async {
    if (!RegExp(r'^\d{4}
      throw const FormatException('Enter exactly four display digits.');
    }
    final method = PaymentMethod(
      id: 'card_${DateTime.now().microsecondsSinceEpoch}',
      label: label.isEmpty ? 'Card •• $lastFour' : label,
      subtitle: 'Local demo metadata only',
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
).hasMatch(lastFour)) {
      throw const FormatException('Enter exactly four display digits.');
    }
    final method = PaymentMethod(
      id: 'card_${DateTime.now().microsecondsSinceEpoch}',
      label: label.isEmpty ? 'Card •• $lastFour' : label,
      subtitle: 'Local demo metadata only',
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
).hasMatch(lastFour)) {
      throw const FormatException('Enter exactly four display digits.');
    }
    final method = PaymentMethod(
      id: 'card_${DateTime.now().microsecondsSinceEpoch}',
      label: label.isEmpty ? 'Card •• $lastFour' : label,
      subtitle: 'Local demo metadata only',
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
).hasMatch(lastFour)) {
      throw const FormatException('Enter exactly four display digits.');
    }
    final method = PaymentMethod(
      id: 'card_${DateTime.now().microsecondsSinceEpoch}',
      label: label.isEmpty ? 'Card •• $lastFour' : label,
      subtitle: 'Local demo metadata only',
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
