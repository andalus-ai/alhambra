import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// Compact invoice-filter empty result.
///
/// Billing owns the message and filter meaning; neutral surface and icon
/// presentation are supplied by the shared Alhambra UI design system.
class BillingInvoiceEmptyState extends StatelessWidget {
  final String message;

  const BillingInvoiceEmptyState({
    super.key,
    this.message = 'No invoices match the current filters',
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SizedBox(
        width: double.infinity,
        child: AHSectionSurface(
          padding: const EdgeInsets.all(24),
          borderRadius: 10,
          child: Column(
            children: [
              const AHIconBadge(
                icon: Icons.receipt_long_outlined,
                size: 48,
                iconSize: 28,
                borderRadius: 10,
              ),
              const SizedBox(height: 10),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
