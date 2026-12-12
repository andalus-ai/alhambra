import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime_core.dart';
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

    test('fulfillment quote is unusable at or after its expiry', () {
      final now = DateTime.utc(2030, 1, 1);
      final quote = FulfillmentQuote(
        id: 'quote-1',
        label: 'Pickup',
        expiresAt: now.add(const Duration(minutes: 5)),
      );

      expect(isFulfillmentQuoteUsable(quote, now: now), isTrue);
      expect(
        isFulfillmentQuoteUsable(
          quote,
          now: now.add(const Duration(minutes: 5)),
        ),
        isFalse,
      );
      expect(
        isFulfillmentQuoteUsable(
          quote,
          now: now.add(const Duration(minutes: 6)),
        ),
        isFalse,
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


    test('runtime activation registers and deactivation removes all contributions',
        () async {
      final runtime = ExtensionRuntime();
      final manager = PluginManager(runtime: runtime);
      final plugin = CommerceOrderingPlugin(
        cart: _Cart(),
        checkout: _Checkout(),
        payment: _Payment(),
        fulfillment: _Fulfillment(),
        orders: _Orders(),
      );

      await manager.activate(plugin);

      expect(
        runtime.views.getAll().map((view) => view.id),
        containsAll([
          CommerceOrderingPlugin.cartViewId,
          CommerceOrderingPlugin.checkoutViewId,
          CommerceOrderingPlugin.ordersViewId,
        ]),
      );
      expect(
        runtime.navigation
            .itemsForGroup(BuiltInNavigationGroups.management.id)
            .map((item) => item.id),
        containsAll([
          'andalus.commerce.cart.navigation',
          'andalus.commerce.checkout.navigation',
          'andalus.commerce.orders.navigation',
        ]),
      );

      await manager.deactivate(CommerceOrderingPlugin.pluginId);

      expect(runtime.views.getAll(), isEmpty);
      expect(
        runtime.navigation
            .itemsForGroup(BuiltInNavigationGroups.management.id),
        isEmpty,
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
