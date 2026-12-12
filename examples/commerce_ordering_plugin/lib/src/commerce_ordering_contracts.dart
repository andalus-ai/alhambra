// Host-owned capability ports for Cart, Checkout and Order.
//
// These contracts deliberately use stable identifiers and display labels.
// They do not define Money, Product, Customer, Payment or Inventory domain
// entities. Implementations must enforce tenant/workspace authorization
// using trusted host context captured by the composition root.

final class CartLineSnapshot {
  CartLineSnapshot({
    required this.id,
    required this.productId,
    required this.title,
    required this.quantity,
    required this.unitPriceLabel,
    required this.lineTotalLabel,
  }) {
    _requireId(id, 'id');
    _requireId(productId, 'productId');
    if (quantity < 1) {
      throw ArgumentError.value(quantity, 'quantity', 'Must be positive.');
    }
  }

  final String id;
  final String productId;
  final String title;
  final int quantity;
  final String unitPriceLabel;
  final String lineTotalLabel;
}

final class CartSnapshot {
  CartSnapshot({
    required this.id,
    required Iterable<CartLineSnapshot> lines,
    required this.totalLabel,
  }) : lines = List.unmodifiable(lines) {
    _requireId(id, 'id');
    final ids = <String>{};
    for (final line in this.lines) {
      if (!ids.add(line.id)) {
        throw ArgumentError('Cart line IDs must be unique.');
      }
    }
  }

  final String id;
  final List<CartLineSnapshot> lines;
  final String totalLabel;
  bool get isEmpty => lines.isEmpty;
}

abstract interface class CommerceCartPort {
  Future<CartSnapshot> readCurrent();
  Future<CartSnapshot> setQuantity({required String lineId, required int quantity});
  Future<CartSnapshot> removeLine({required String lineId});
}

final class CheckoutOption {
  CheckoutOption({required this.id, required this.label, this.description = ''}) {
    _requireId(id, 'id');
  }

  final String id;
  final String label;
  final String description;
}

final class CheckoutDraft {
  CheckoutDraft({
    required this.id,
    required this.cartId,
    required Iterable<CheckoutOption> paymentOptions,
    required Iterable<CheckoutOption> fulfillmentOptions,
    required this.totalLabel,
  })  : paymentOptions = List.unmodifiable(paymentOptions),
        fulfillmentOptions = List.unmodifiable(fulfillmentOptions) {
    _requireId(id, 'id');
    _requireId(cartId, 'cartId');
    _requireUniqueOptions(this.paymentOptions, 'payment');
    _requireUniqueOptions(this.fulfillmentOptions, 'fulfillment');
  }

  final String id;
  final String cartId;
  final List<CheckoutOption> paymentOptions;
  final List<CheckoutOption> fulfillmentOptions;
  final String totalLabel;
}

final class PaymentAuthorization {
  PaymentAuthorization({required this.id, required this.statusLabel}) {
    _requireId(id, 'id');
  }

  final String id;
  final String statusLabel;
}

final class FulfillmentQuote {
  FulfillmentQuote({
    required this.id,
    required this.label,
    required this.expiresAt,
  }) {
    _requireId(id, 'id');
  }

  final String id;
  final String label;
  final DateTime expiresAt;
}

abstract interface class CommerceCheckoutPort {
  Future<CheckoutDraft> createDraft({required String cartId});
  Future<String> placeOrder({
    required String checkoutId,
    required String paymentAuthorizationId,
    required String fulfillmentQuoteId,
  });
}

abstract interface class CommercePaymentPort {
  /// Must be called only after explicit user confirmation in the host UI.
  Future<PaymentAuthorization> authorize({
    required String checkoutId,
    required String paymentOptionId,
  });
}

abstract interface class CommerceFulfillmentPort {
  Future<FulfillmentQuote> quote({
    required String checkoutId,
    required String fulfillmentOptionId,
  });
}

final class OrderSummary {
  OrderSummary({
    required this.id,
    required this.reference,
    required this.statusLabel,
    required this.totalLabel,
    required this.createdAt,
  }) {
    _requireId(id, 'id');
  }

  final String id;
  final String reference;
  final String statusLabel;
  final String totalLabel;
  final DateTime createdAt;
}

abstract interface class CommerceOrderPort {
  Future<List<OrderSummary>> readRecent({int limit = 20});
}

void _requireId(String value, String field) {
  if (value.trim().isEmpty || value != value.trim()) {
    throw ArgumentError.value(value, field, 'Must be a non-empty stable ID.');
  }
}

void _requireUniqueOptions(List<CheckoutOption> options, String kind) {
  final ids = <String>{};
  for (final option in options) {
    if (!ids.add(option.id)) {
      throw ArgumentError('Duplicate $kind option ID: ${option.id}.');
    }
  }
}

/// Returns whether a fulfillment quote is still valid at the supplied instant.
///
/// This is a presentation guard only. The host service MUST independently
/// validate quote ownership, checkout association and expiry when placing an
/// order; client clocks and UI state are not authorization boundaries.
bool isFulfillmentQuoteUsable(
  FulfillmentQuote quote, {
  DateTime? now,
}) {
  return quote.expiresAt.isAfter(now ?? DateTime.now());
}
