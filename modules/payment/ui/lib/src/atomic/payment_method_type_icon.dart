import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:flutter/material.dart';

/// Atomic icon for one saved payment-method category.
class PaymentMethodTypeIcon extends StatelessWidget {
  const PaymentMethodTypeIcon({
    super.key,
    required this.type,
    this.size = 20,
    this.color,
  });

  final PaymentMethodType type;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => Icon(
        _iconFor(type),
        size: size,
        color: color ?? Theme.of(context).colorScheme.primary,
      );

  IconData _iconFor(PaymentMethodType type) => switch (type) {
        PaymentMethodType.cash => Icons.payments_outlined,
        PaymentMethodType.card => Icons.credit_card,
        PaymentMethodType.bankTransfer => Icons.account_balance,
        PaymentMethodType.qr => Icons.qr_code,
        PaymentMethodType.wallet => Icons.account_balance_wallet,
        PaymentMethodType.corporate => Icons.business,
      };
}
