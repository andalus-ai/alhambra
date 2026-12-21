import 'payment_method.dart';

/// Host-owned persistence boundary for safe payment-method metadata.
///
/// Implementations must enforce authenticated ownership and tenant scope
/// outside this client-side contract. Do not persist raw payment credentials.
abstract interface class PaymentMethodRepository {
  Future<List<PaymentMethod>> fetchPaymentMethods();

  Future<void> savePaymentMethod(PaymentMethod method);

  Future<void> removePaymentMethod(String id);
}
