import 'package:commerce_ordering_plugin/commerce_ordering_plugin.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Commerce ordering contracts', () {
    test('cart line rejects non-positive quantities', () {
      expect(
        () => CartLineSnapshot(
          id: 'line-1',
          productId: 'product-1',
          title: 'Tea',
          quantity: 0,
          unitPriceLabel: 'Rp 10.000',
          lineTotalLabel: 'Rp 0',
        ),
        throwsArgumentError,
      );
    });

    test('cart snapshot rejects duplicate line IDs', () {
      CartLineSnapshot line() => CartLineSnapshot(
            id: 'line-1',
            productId: 'product-1',
            title: 'Tea',
            quantity: 1,
            unitPriceLabel: 'Rp 10.000',
            lineTotalLabel: 'Rp 10.000',
          );
      expect(
        () => CartSnapshot(
          id: 'cart-1',
          lines: [line(), line()],
          totalLabel: 'Rp 20.000',
        ),
        throwsArgumentError,
      );
    });

    test('checkout draft rejects duplicate option IDs', () {
      final option = CheckoutOption(id: 'cash', label: 'Cash');
      expect(
        () => CheckoutDraft(
          id: 'checkout-1',
          cartId: 'cart-1',
          paymentOptions: [option, option],
          fulfillmentOptions: [CheckoutOption(id: 'pickup', label: 'Pickup')],
          totalLabel: 'Rp 10.000',
        ),
        throwsArgumentError,
      );
    });

    test('metadata declares distinct Cart, Checkout and Order capabilities', () {
      final plugin = CommerceOrderingPlugin(
        cart: _Cart(),
        checkout: _Checkout(),
        payment: _Payment(),
        fulfillment: _Fulfillment(),
        orders: _Orders(),
      );
      expect(plugin.metadata.id, CommerceOrderingPlugin.pluginId);
      expect(
        plugin.metadata.capabilities.map((capability) => capability.value),
        containsAll([
          'commerce.cart.read',
          'commerce.cart.write',
          'commerce.checkout',
          'commerce.payment.authorization',
          'commerce.fulfillment.quote',
          'commerce.order.read',
          'commerce.order.submit',
        ]),
      );
    });
  });
}

class _Cart implements CommerceCartPort {
  @override
  Future<CartSnapshot> readCurrent() async =>
      CartSnapshot(id: 'cart-1', lines: [], totalLabel: 'Rp 0');

  @override
  Future<CartSnapshot> removeLine({required String lineId}) => readCurrent();

  @override
  Future<CartSnapshot> setQuantity({required String lineId, required int quantity}) =>
      readCurrent();
}

class _Checkout implements CommerceCheckoutPort {
  @override
  Future<CheckoutDraft> createDraft({required String cartId}) async =>
      CheckoutDraft(
        id: 'checkout-1',
        cartId: cartId,
        paymentOptions: [CheckoutOption(id: 'cash', label: 'Cash')],
        fulfillmentOptions: [CheckoutOption(id: 'pickup', label: 'Pickup')],
        totalLabel: 'Rp 0',
      );

  @override
  Future<String> placeOrder({
    required String checkoutId,
    required String paymentAuthorizationId,
    required String fulfillmentQuoteId,
  }) async => 'order-1';
}

class _Payment implements CommercePaymentPort {
  @override
  Future<PaymentAuthorization> authorize({
    required String checkoutId,
    required String paymentOptionId,
  }) async => PaymentAuthorization(id: 'authorization-1', statusLabel: 'Authorized');
}

class _Fulfillment implements CommerceFulfillmentPort {
  @override
  Future<FulfillmentQuote> quote({
    required String checkoutId,
    required String fulfillmentOptionId,
  }) async => FulfillmentQuote(
        id: 'quote-1',
        label: 'Pickup',
        expiresAt: DateTime.utc(2030),
      );
}

class _Orders implements CommerceOrderPort {
  @override
  Future<List<OrderSummary>> readRecent({int limit = 20}) async => [];
}
