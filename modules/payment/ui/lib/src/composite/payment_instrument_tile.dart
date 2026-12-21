import 'package:alhambra_payment_core/alhambra_payment_core.dart';
import 'package:flutter/material.dart';

import '../atomic/payment_status_mark.dart';

/// Domain-aware composite that assembles instrument identity, default marker
/// and caller-owned selection into one reusable presentation row.
///
/// It does not load instruments, select a default, authorize a payment or
/// retain mutable selection state.
class PaymentInstrumentTile extends StatelessWidget {
  const PaymentInstrumentTile({
    super.key,
    required this.instrument,
    this.selected = false,
    this.status,
    this.statusLabel,
    this.onTap,
  });

  final PaymentInstrument instrument;
  final bool selected;
  final PaymentStatus? status;
  final String? statusLabel;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final subtitle = [
      if (instrument.brand != null) instrument.brand!,
      if (instrument.lastFour != null) '•••• ${instrument.lastFour}',
      if (instrument.isDefault) 'Default',
    ].join(' · ');

    return ListTile(
      onTap: onTap,
      leading: Icon(_iconFor(instrument.type)),
      title: Text(instrument.displayName),
      subtitle: subtitle.isEmpty ? null : Text(subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status != null)
            PaymentStatusMark(status: status!, label: statusLabel),
          if (selected) ...[
            if (status != null) const SizedBox(width: 8),
            Icon(Icons.check_circle, color: Theme.of(context).colorScheme.primary),
          ],
        ],
      ),
    );
  }

  IconData _iconFor(PaymentInstrumentType type) => switch (type) {
        PaymentInstrumentType.card => Icons.credit_card,
        PaymentInstrumentType.bankAccount ||
        PaymentInstrumentType.bankTransfer => Icons.account_balance,
        PaymentInstrumentType.qr => Icons.qr_code,
        PaymentInstrumentType.wallet => Icons.account_balance_wallet,
        PaymentInstrumentType.cash => Icons.payments_outlined,
        PaymentInstrumentType.corporateAccount => Icons.business,
        PaymentInstrumentType.other => Icons.payment,
      };
}
