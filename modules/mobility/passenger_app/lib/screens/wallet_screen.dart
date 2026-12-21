import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/wallet_model.dart';
import '../providers/observability_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/sync_queue_provider.dart';
import '../providers/wallet_provider.dart';
import '../repositories/payment_gateway_repository.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/connectivity_banner.dart';
import '../widgets/common/section_header.dart';
import '../widgets/wallet/wallet_widgets.dart';

/// 2.15 Payments & Wallet
/// Payment method list, wallet balance, top-up, transaction history,
/// rewards/cashback, auto top-up.
class WalletScreen extends ConsumerWidget {
  const WalletScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final wallet = ref.watch(walletProvider);
    final notifier = ref.read(walletProvider.notifier);
    final methods = ref.watch(paymentMethodsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Wallet & Payments')),
      body: OfflineAwareScaffoldBody(
        child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          WalletBalanceCard(balance: wallet.balance, onTopUp: () => _showTopUpSheet(context, ref)),
          const SizedBox(height: 22),
          SectionHeader(title: 'Payment methods', actionLabel: 'Add new', onAction: () => _showAddCardSheet(context, ref)),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                for (final m in methods)
                  ListTile(
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(10)),
                      child: Icon(_iconFor(m.type), size: 17, color: AppColors.primary),
                    ),
                    title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text(m.subtitle, style: const TextStyle(fontSize: 11.5)),
                    trailing: m.isDefault
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                            child: const Text('Default', style: TextStyle(color: AppColors.primary, fontSize: 10.5, fontWeight: FontWeight.w800)),
                          )
                        : const Icon(Icons.chevron_right_rounded, color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Auto top-up'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: SwitchListTile.adaptive(
              contentPadding: EdgeInsets.zero,
              value: wallet.autoTopUpEnabled,
              activeColor: AppColors.primary,
              onChanged: notifier.toggleAutoTopUp,
              title: const Text('Auto top-up', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
              subtitle: Text('Top up automatically below Rp ${wallet.autoTopUpThreshold.toStringAsFixed(0)}',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Transaction history'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                for (final t in wallet.transactions) TransactionTile(transaction: t),
              ],
            ),
          ),
        ],
        ),
      ),
    );
  }

  IconData _iconFor(PaymentMethodType type) {
    switch (type) {
      case PaymentMethodType.cash:
        return Icons.payments_rounded;
      case PaymentMethodType.card:
        return Icons.credit_card_rounded;
      case PaymentMethodType.bankTransfer:
        return Icons.account_balance_rounded;
      case PaymentMethodType.qr:
        return Icons.qr_code_rounded;
      case PaymentMethodType.wallet:
        return Icons.account_balance_wallet_rounded;
      case PaymentMethodType.corporate:
        return Icons.business_center_rounded;
    }
  }

  void _showTopUpSheet(BuildContext context, WidgetRef ref) {
    final amounts = [50000.0, 100000.0, 200000.0, 500000.0];
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Top up wallet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: amounts.map((a) {
                return OutlinedButton(
                  onPressed: () {
                    final isOnline = ref.read(isOnlineProvider);
                    Navigator.of(sheetContext).pop();
                    if (isOnline) {
                      ref.read(walletProvider.notifier).topUp(a);
                      ref.read(analyticsServiceProvider).logWalletTopUp(a, 'quick_amount');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Rp ${a.toStringAsFixed(0)} added to your wallet')),
                      );
                    } else {
                      ref.read(syncQueueProvider.notifier).enqueueWalletTopUp(a);
                      ref.read(analyticsServiceProvider).logWalletTopUp(a, 'quick_amount_queued_offline');
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            "You're offline — Rp ${a.toStringAsFixed(0)} top-up is queued and will complete once you're back online",
                          ),
                        ),
                      );
                    }
                  },
                  child: Text('Rp ${a.toStringAsFixed(0)}'),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text('or', style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () async {
                Navigator.of(sheetContext).pop();
                await _payWithStripe(context, ref, 100000);
              },
              icon: const Icon(Icons.credit_card_rounded, size: 18),
              label: const Text('Pay Rp 100.000 with card (Stripe)'),
              style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
            ),
            const SizedBox(height: 16),
            AppPrimaryButton(label: 'Close', onPressed: () => Navigator.of(sheetContext).pop()),
          ],
        ),
      ),
    );
  }

  Future<void> _payWithStripe(BuildContext context, WidgetRef ref, double amount) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(const SnackBar(content: Text('Opening secure payment sheet…')));

    final result = await ref.read(paymentGatewayRepositoryProvider).payWithCard(
          amount, // Stripe expects the smallest currency unit server-side; convert there.
          currency: 'idr',
        );

    switch (result.outcome) {
      case PaymentOutcome.success:
        await ref.read(walletProvider.notifier).topUp(amount);
        ref.read(analyticsServiceProvider).logWalletTopUp(amount, 'stripe_card');
        messenger.showSnackBar(SnackBar(content: Text('Payment successful — Rp ${amount.toStringAsFixed(0)} added')));
        break;
      case PaymentOutcome.cancelled:
        messenger.showSnackBar(const SnackBar(content: Text('Payment cancelled')));
        break;
      case PaymentOutcome.failed:
        messenger.showSnackBar(
          SnackBar(content: Text('Payment needs a backend to process (see repositories/payment_gateway_repository.dart): ${result.errorMessage}')),
        );
        break;
    }
  }

  void _showAddCardSheet(BuildContext context, WidgetRef ref) {
    final lastFourController = TextEditingController();
    final labelController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add payment method (demo metadata)',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: lastFourController,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                hintText: 'Last four digits (demo only)',
                prefixIcon: Icon(Icons.credit_card_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: labelController,
              decoration: const InputDecoration(
                hintText: 'Label (optional, e.g. "Personal Visa")',
                prefixIcon: Icon(Icons.label_rounded),
              ),
            ),
            const SizedBox(height: 16),
            AppPrimaryButton(
              label: 'Save display method',
              onPressed: () {
                final lastFour = lastFourController.text.trim();
                if (!RegExp(r'^\d{4}$').hasMatch(lastFour)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Enter exactly four digits')),
                  );
                  return;
                }
                ref.read(paymentMethodsProvider.notifier).addCard(
                      lastFour,
                      labelController.text.trim(),
                    );
                Navigator.of(sheetContext).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Demo payment method added')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
