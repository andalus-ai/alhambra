import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/promotion_model.dart';

/// Card representing a single promo offer with a copyable code.
class PromoOfferCard extends StatelessWidget {
  final PromoOffer offer;
  final VoidCallback onCopyCode;

  const PromoOfferCard({super.key, required this.offer, required this.onCopyCode});

  IconData get _icon {
    switch (offer.type) {
      case PromoOfferType.discount:
        return Icons.percent_rounded;
      case PromoOfferType.cashback:
        return Icons.savings_rounded;
      case PromoOfferType.freeRide:
        return Icons.card_giftcard_rounded;
      case PromoOfferType.seasonal:
        return Icons.celebration_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final daysLeft = offer.expiresAt.difference(DateTime.now()).inDays;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.surfaceMuted, width: 1.4),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(color: AppColors.tertiary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
            child: Icon(_icon, color: AppColors.tertiary, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(offer.title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                const SizedBox(height: 3),
                Text(offer.description, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                const SizedBox(height: 6),
                Text('Expires in $daysLeft day${daysLeft == 1 ? '' : 's'}',
                    style: const TextStyle(fontSize: 10.5, color: AppColors.tertiary, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          OutlinedButton(
            onPressed: onCopyCode,
            style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
            child: Text(offer.code, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.5)),
          ),
        ],
      ),
    );
  }
}

/// Membership / loyalty tier summary card.
class LoyaltyTierCard extends StatelessWidget {
  final int points;
  final String tierLabel;
  final int pointsToNextTier;

  const LoyaltyTierCard({super.key, required this.points, required this.tierLabel, required this.pointsToNextTier});

  @override
  Widget build(BuildContext context) {
    final progress = (points / (points + pointsToNextTier)).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFFFFC371), Color(0xFFFF7A59)]),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.workspace_premium_rounded, color: Colors.white, size: 22),
              const SizedBox(width: 8),
              Text('$tierLabel member', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
            ],
          ),
          const SizedBox(height: 4),
          Text('$points points', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22)),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(Colors.white),
            ),
          ),
          const SizedBox(height: 6),
          Text('$pointsToNextTier points to next tier',
              style: const TextStyle(color: Colors.white70, fontSize: 11.5, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
