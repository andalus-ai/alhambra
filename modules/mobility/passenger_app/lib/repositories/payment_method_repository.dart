import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import '../core/storage/local_store.dart';

/// Passenger's local demo adapter for Payment Core's repository port.
///
/// This reads safe display metadata from the legacy key and writes to the
/// versioned key so existing installations remain readable and rollback-safe.
/// It is not a token vault, payment provider,
/// authorization boundary or production persistence service.
class PassengerLocalPaymentMethodRepository implements PaymentMethodRepository {
  PassengerLocalPaymentMethodRepository({
    this.storageKey = legacyStorageKey,
  });

  static const legacyStorageKey = 'wallet_payment_methods';
  static const versionedStorageKey = 'passenger_payment_methods_v1';

  final String storageKey;

  static const _defaults = <PaymentMethod>[
    PaymentMethod(
      id: 'cash',
      label: 'Cash',
      subtitle: 'Pay driver directly',
      type: PaymentMethodType.cash,
      isDefault: true,
    ),
    PaymentMethod(
      id: 'card',
      label: 'Visa •• 4821',
      subtitle: 'Expires 08/28',
      type: PaymentMethodType.card,
    ),
    PaymentMethod(
      id: 'wallet',
      label: 'Wallet',
      subtitle: 'In-app balance',
      type: PaymentMethodType.wallet,
    ),
    PaymentMethod(
      id: 'qr',
      label: 'QRIS',
      subtitle: 'Scan to pay',
      type: PaymentMethodType.qr,
    ),
    PaymentMethod(
      id: 'corporate',
      label: 'Corporate account',
      subtitle: 'Acme Inc.',
      type: PaymentMethodType.corporate,
    ),
  ];

  @override
  Future<List<PaymentMethod>> fetchPaymentMethods() async {
    final versioned = storageKey == legacyStorageKey
        ? await LocalStore.getJson(versionedStorageKey)
        : null;
    final saved = versioned ?? await LocalStore.getJson(storageKey);
    if (saved == null) return List.unmodifiable(_defaults);
    if (versioned != null && versioned['schemaVersion'] != 1) {
      throw const FormatException('Unsupported versioned payment-method schema.');
    }
    final rawMethods = saved['methods'];
    if (rawMethods is! List) {
      throw const FormatException('Saved payment methods must contain a methods list.');
    }
    final methods = rawMethods.map((raw) {
      if (raw is! Map) {
        throw const FormatException('Saved payment method must be an object.');
      }
      return PaymentMethod.fromJson(Map<String, Object?>.from(raw));
    }).toList(growable: false);
    return List.unmodifiable(methods);
  }

  @override
  Future<void> savePaymentMethod(PaymentMethod method) async {
    final methods = (await fetchPaymentMethods()).toList();
    final index = methods.indexWhere((value) => value.id == method.id);
    if (index < 0) {
      methods.add(method);
    } else {
      methods[index] = method;
    }
    await _persist(methods);
  }

  @override
  Future<void> removePaymentMethod(String id) async {
    final methods = (await fetchPaymentMethods())
        .where((method) => method.id != id)
        .toList(growable: false);
    await _persist(methods);
  }

  Future<void> _persist(List<PaymentMethod> methods) =>
      LocalStore.setJson(
        storageKey == legacyStorageKey ? versionedStorageKey : storageKey,
        {
          'schemaVersion': 1,
          'methods': methods.map((method) => method.toJson()).toList(),
        },
      );
}
