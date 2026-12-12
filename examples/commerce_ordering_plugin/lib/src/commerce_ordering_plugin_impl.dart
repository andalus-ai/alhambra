import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import 'commerce_ordering_contracts.dart';
import 'commerce_ordering_views.dart';

/// Host-composed Cart, Checkout and Order contribution pack.
///
/// All persistence, authorization, payment execution, fulfillment execution,
/// pricing and customer identity remain host/service responsibilities.
final class CommerceOrderingPlugin implements AlhambraPlugin {
  CommerceOrderingPlugin({
    required this.cart,
    required this.checkout,
    required this.payment,
    required this.fulfillment,
    required this.orders,
  });

  static const pluginId = 'andalus.commerce.ordering';
  static const cartViewId = 'andalus.commerce.cart.view';
  static const checkoutViewId = 'andalus.commerce.checkout.view';
  static const ordersViewId = 'andalus.commerce.orders.view';

  final CommerceCartPort cart;
  final CommerceCheckoutPort checkout;
  final CommercePaymentPort payment;
  final CommerceFulfillmentPort fulfillment;
  final CommerceOrderPort orders;

  @override
  PluginMetadata get metadata => const PluginMetadata(
        id: pluginId,
        name: 'Commerce Ordering',
        version: '0.1.0',
        description: 'Host-composed Cart, Checkout and Order workflows.',
        capabilities: [
          CapabilityId('commerce.cart.read'),
          CapabilityId('commerce.cart.write'),
          CapabilityId('commerce.checkout'),
          CapabilityId('commerce.payment.authorization'),
          CapabilityId('commerce.fulfillment.quote'),
          CapabilityId('commerce.order.read'),
          CapabilityId('commerce.order.submit'),
        ],
      );

  @override
  Future<void> activate(PluginContext context) async {
    context.ui.views.register(ViewContribution(
      id: cartViewId,
      ownerId: context.pluginId,
      title: 'Cart',
      icon: null,
      preferredPlacement: ViewPlacement.sidebar,
      builder: (_) => CommerceCartView(cart: cart),
    ));
    context.ui.navigation.register(NavigationContribution(
      id: 'andalus.commerce.cart.navigation',
      ownerId: context.pluginId,
      groupId: BuiltInNavigationGroups.management.id,
      label: 'Cart',
      viewId: cartViewId,
      order: 60,
    ));

    context.ui.views.register(ViewContribution(
      id: checkoutViewId,
      ownerId: context.pluginId,
      title: 'Checkout',
      icon: null,
      preferredPlacement: ViewPlacement.sidebar,
      builder: (_) => CommerceCheckoutView(
        cart: cart,
        checkout: checkout,
        payment: payment,
        fulfillment: fulfillment,
      ),
    ));
    context.ui.navigation.register(NavigationContribution(
      id: 'andalus.commerce.checkout.navigation',
      ownerId: context.pluginId,
      groupId: BuiltInNavigationGroups.management.id,
      label: 'Checkout',
      viewId: checkoutViewId,
      order: 70,
    ));

    context.ui.views.register(ViewContribution(
      id: ordersViewId,
      ownerId: context.pluginId,
      title: 'Orders',
      icon: null,
      preferredPlacement: ViewPlacement.sidebar,
      builder: (_) => CommerceOrdersView(orders: orders),
    ));
    context.ui.navigation.register(NavigationContribution(
      id: 'andalus.commerce.orders.navigation',
      ownerId: context.pluginId,
      groupId: BuiltInNavigationGroups.management.id,
      label: 'Orders',
      viewId: ordersViewId,
      order: 80,
    ));
  }

  @override
  Future<void> deactivate(PluginContext context) async {}
}
