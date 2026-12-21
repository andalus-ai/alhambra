import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:flutter/material.dart';

/// Atomic visual representation of a payment status.
///
/// It renders a caller-supplied status and owns no payment policy, state,
/// navigation, persistence or authorization.
class PaymentStatusMark extends StatelessWidget {
  const PaymentStatusMark({
    super.key,
    required this.status,
    this.showLabel = true,
    this.label,
  });

  final PaymentStatus status;
  final bool showLabel;

  /// Supply a host-localized label when the component is used in an app.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      PaymentStatus.captured || PaymentStatus.refunded => Colors.green,
      PaymentStatus.failed || PaymentStatus.cancelled || PaymentStatus.voided => Colors.red,
      PaymentStatus.requiresAction => Colors.orange,
      _ => Theme.of(context).colorScheme.primary,
    };
    return Semantics(
      label: label ?? 'Payment status: ${status.name}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.circle, size: 9, color: color),
          if (showLabel) ...[
            const SizedBox(width: 6),
            Text(label ?? status.name),
          ],
        ],
      ),
    );
  }
}
