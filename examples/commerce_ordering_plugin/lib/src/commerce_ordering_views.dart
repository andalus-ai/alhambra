// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import 'commerce_ordering_contracts.dart';

class CommerceCartView extends StatefulWidget {
  const CommerceCartView({super.key, required this.cart});
  final CommerceCartPort cart;

  @override
  State<CommerceCartView> createState() => _CommerceCartViewState();
}

class _CommerceCartViewState extends State<CommerceCartView> {
  late Future<CartSnapshot> _snapshot;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant CommerceCartView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cart != widget.cart) _reload();
  }

  void _reload() => _snapshot = widget.cart.readCurrent();

  Future<void> _mutate(Future<CartSnapshot> Function() action) async {
    try {
      final next = await action();
      if (!mounted) return;
      setState(() => _snapshot = Future.value(next));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cart update failed: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<CartSnapshot>(
        future: _snapshot,
        builder: (context, state) {
          if (state.hasError) return _ErrorView(error: state.error);
          if (!state.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final cart = state.requireData;
          if (cart.isEmpty) return const Center(child: Text('Your cart is empty.'));
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              for (final line in cart.lines)
                ListTile(
                  title: Text(line.title),
                  subtitle: Text('${line.quantity} × ${line.unitPriceLabel}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Decrease quantity',
                        onPressed: () => _mutate(() => line.quantity == 1
                            ? widget.cart.removeLine(lineId: line.id)
                            : widget.cart.setQuantity(
                                lineId: line.id,
                                quantity: line.quantity - 1,
                              )),
                        icon: const Icon(Icons.remove),
                      ),
                      IconButton(
                        tooltip: 'Increase quantity',
                        onPressed: () => _mutate(() => widget.cart.setQuantity(
                              lineId: line.id,
                              quantity: line.quantity + 1,
                            )),
                        icon: const Icon(Icons.add),
                      ),
                      IconButton(
                        tooltip: 'Remove item',
                        onPressed: () => _mutate(
                          () => widget.cart.removeLine(lineId: line.id),
                        ),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                ),
              const Divider(),
              ListTile(title: const Text('Total'), trailing: Text(cart.totalLabel)),
            ],
          );
        },
      );
}

class CommerceCheckoutView extends StatefulWidget {
  const CommerceCheckoutView({
    super.key,
    required this.cart,
    required this.checkout,
    required this.payment,
    required this.fulfillment,
  });

  final CommerceCartPort cart;
  final CommerceCheckoutPort checkout;
  final CommercePaymentPort payment;
  final CommerceFulfillmentPort fulfillment;

  @override
  State<CommerceCheckoutView> createState() => _CommerceCheckoutViewState();
}

class _CommerceCheckoutViewState extends State<CommerceCheckoutView> {
  CheckoutDraft? _draft;
  CheckoutOption? _paymentOption;
  CheckoutOption? _fulfillmentOption;
  PaymentAuthorization? _authorization;
  FulfillmentQuote? _quote;
  String? _orderId;
  Object? _error;
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    setState(() { _busy = true; _error = null; });
    try {
      await action();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = _draft;
    final quote = _quote;
    final quoteUsable = quote != null && isFulfillmentQuoteUsable(quote);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (_error != null) Text('Checkout error: $_error'),
        if (_orderId != null) Text('Order created: $_orderId'),
        if (draft == null)
          FilledButton(
            onPressed: _busy ? null : () => _run(() async {
              final cart = await widget.cart.readCurrent();
              if (cart.isEmpty) throw StateError('Cart is empty.');
              final value = await widget.checkout.createDraft(cartId: cart.id);
              if (!mounted) return;
              if (value.paymentOptions.isEmpty || value.fulfillmentOptions.isEmpty) {
                throw StateError('No eligible payment or fulfillment options.');
              }
              setState(() {
                _draft = value;
                _paymentOption = value.paymentOptions.first;
                _fulfillmentOption = value.fulfillmentOptions.first;
              });
            }),
            child: const Text('Start checkout'),
          )
        else ...[
          Text('Checkout total: ${draft.totalLabel}'),
          DropdownButton<CheckoutOption>(
            value: _paymentOption,
            isExpanded: true,
            items: [
              for (final option in draft.paymentOptions)
                DropdownMenuItem(value: option, child: Text(option.label)),
            ],
            onChanged: _busy ? null : (value) => setState(() {
              _paymentOption = value;
              _authorization = null;
            }),
          ),
          FilledButton(
            onPressed: _busy || _paymentOption == null ? null : () => _run(() async {
              final result = await widget.payment.authorize(
                checkoutId: draft.id,
                paymentOptionId: _paymentOption!.id,
              );
              if (!mounted) return;
              setState(() => _authorization = result);
            }),
            child: const Text('Authorize selected payment'),
          ),
          if (_authorization != null) Text('Payment: ${_authorization!.statusLabel}'),
          DropdownButton<CheckoutOption>(
            value: _fulfillmentOption,
            isExpanded: true,
            items: [
              for (final option in draft.fulfillmentOptions)
                DropdownMenuItem(value: option, child: Text(option.label)),
            ],
            onChanged: _busy ? null : (value) => setState(() {
              _fulfillmentOption = value;
              _quote = null;
            }),
          ),
          FilledButton(
            onPressed: _busy || _fulfillmentOption == null ? null : () => _run(() async {
              final result = await widget.fulfillment.quote(
                checkoutId: draft.id,
                fulfillmentOptionId: _fulfillmentOption!.id,
              );
              if (!mounted) return;
              setState(() => _quote = result);
            }),
            child: const Text('Get fulfillment quote'),
          ),
          if (quote != null) Text('Fulfillment: ${quote.label}'),
          if (quote != null && !quoteUsable)
            const Text('Fulfillment quote expired. Request a new quote before placing the order.'),
          FilledButton(
            onPressed: _busy || _authorization == null || !quoteUsable || _orderId != null
                ? null
                : () => _run(() async {
                    final currentQuote = _quote;
                    if (currentQuote == null ||
                        !isFulfillmentQuoteUsable(currentQuote)) {
                      throw StateError('Fulfillment quote has expired. Request a new quote.');
                    }
                    final id = await widget.checkout.placeOrder(
                      checkoutId: draft.id,
                      paymentAuthorizationId: _authorization!.id,
                      fulfillmentQuoteId: currentQuote.id,
                    );
                    if (!mounted) return;
                    setState(() => _orderId = id);
                  }),
            child: const Text('Place order'),
          ),
        ],
        if (_busy) const LinearProgressIndicator(),
      ],
    );
  }
}

class CommerceOrdersView extends StatefulWidget {
  const CommerceOrdersView({super.key, required this.orders});
  final CommerceOrderPort orders;

  @override
  State<CommerceOrdersView> createState() => _CommerceOrdersViewState();
}

class _CommerceOrdersViewState extends State<CommerceOrdersView> {
  late Future<List<OrderSummary>> _orders;

  @override
  void initState() {
    super.initState();
    _orders = widget.orders.readRecent();
  }

  @override
  void didUpdateWidget(covariant CommerceOrdersView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.orders != widget.orders) {
      _orders = widget.orders.readRecent();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<List<OrderSummary>>(
        future: _orders,
        builder: (context, state) {
          if (state.hasError) return _ErrorView(error: state.error);
          if (!state.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.requireData.isEmpty) {
            return const Center(child: Text('No recent orders.'));
          }
          return ListView(
            children: [
              for (final order in state.requireData)
                ListTile(
                  title: Text(order.reference),
                  subtitle: Text(order.statusLabel),
                  trailing: Text(order.totalLabel),
                ),
            ],
          );
        },
      );
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error});
  final Object? error;

  @override
  Widget build(BuildContext context) => Center(
        child: Text('Unable to load data: $error'),
      );
}
