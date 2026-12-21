import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:flutter/material.dart';

import '../atomic/payment_method_type_icon.dart';

/// Composite presentation of saved-method metadata.
///
/// The host owns selection, localization, repository access and payment
/// actions. This widget only renders the supplied value and emits [onTap].
class PaymentMethodTile extends StatelessWidget {
  const PaymentMethodTile({
    super.key,
    required this.method,
    this.defaultLabel,
    this.selected = false,
    this.selectedLabel,
    this.onTap,
  });

  final PaymentMethod method;
  final String? defaultLabel;
  final bool selected;
  final String? selectedLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final trailing = <Widget>[
      if (method.isDefault && defaultLabel != null)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            defaultLabel!,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onPrimaryContainer,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      if (selected)
        Semantics(
          label: selectedLabel,
          child: Icon(
            Icons.check_circle,
            color: Theme.of(context).colorScheme.primary,
          ),
        )
      else if (onTap != null)
        const Icon(Icons.chevron_right_rounded),
    ];

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: PaymentMethodTypeIcon(type: method.type),
      ),
      title: Text(method.label),
      subtitle: method.subtitle.isEmpty ? null : Text(method.subtitle),
      trailing: trailing.isEmpty
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: trailing,
            ),
    );
  }
}
