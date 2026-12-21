import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/wallet_model.dart';

final _currencyFmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

/// Hero balance card with a gradient background, reused at the top of the
/// Wallet screen.
class WalletBalanceCard extends StatelessWidget {
  final double balance;
  final VoidCallback onTopUp;

  const WalletBalanceCard({super.key, required this.balance, required this.onTopUp});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: AppColors.heroGradient, begin: Alignment.topLeft, end: Alignment.bottomRight),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Wallet balance', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 12.5)),
          const SizedBox(height: 6),
          Text(_currencyFmt.format(balance),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 26)),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onTopUp,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Top up'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary),
            ),
          ),
        ],
      ),
    );
  }
}

/// Single transaction row for wallet/transaction history lists.
class TransactionTile extends StatelessWidget {
  final WalletTransaction transaction;
  const TransactionTile({super.key, required this.transaction});

  IconData get _icon {
    switch (transaction.type) {
      case WalletTransactionType.topUp:
        return Icons.add_circle_rounded;
      case WalletTransactionType.rideCharge:
        return Icons.directions_car_filled_rounded;
      case WalletTransactionType.cashback:
        return Icons.savings_rounded;
      case WalletTransactionType.refund:
        return Icons.undo_rounded;
      case WalletTransactionType.reward:
        return Icons.card_giftcard_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.amount >= 0;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isCredit ? AppColors.success : AppColors.danger).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(_icon, size: 18, color: isCredit ? AppColors.success : AppColors.danger),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(transaction.label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                const SizedBox(height: 2),
                Text('${transaction.date.day}/${transaction.date.month}/${transaction.date.year}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
              ],
            ),
          ),
          Text(
            '${isCredit ? '+' : ''}${_currencyFmt.format(transaction.amount)}',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: isCredit ? AppColors.success : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
