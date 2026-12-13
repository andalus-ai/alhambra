import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/promotion_model.dart';
import '../providers/promotions_provider.dart';
import '../widgets/common/section_header.dart';
import '../widgets/promo/promo_widgets.dart';

/// 2.16 Promotions & Rewards
/// Promo codes, referral program, loyalty points, membership tiers,
/// seasonal campaigns, coupons, personalized offers.
///
/// [deepLinkCode] is set when the screen is opened via a shared promo link
/// (e.g. `passengerapp://promo/RIDE20` — see `lib/core/routing/app_router.dart`)
/// so the passenger sees which code they arrived to redeem.
class PromotionsScreen extends ConsumerWidget {
  final String? deepLinkCode;
  const PromotionsScreen({super.key, this.deepLinkCode});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offers = ref.watch(promoOffersProvider);
    final loyalty = ref.watch(loyaltyStateProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Promotions & Rewards')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          if (deepLinkCode != null) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.success, width: 1.2),
              ),
              child: Row(
                children: [
                  const Icon(Icons.link_rounded, color: AppColors.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'You opened a shared link for code $deepLinkCode — copy it below to use it at checkout.',
                      style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          LoyaltyTierCard(points: loyalty.points, tierLabel: loyalty.tier.label, pointsToNextTier: loyalty.pointsToNextTier),
          const SizedBox(height: 20),
          SectionHeader(title: 'Referral program'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Invite friends, earn Rp 25.000', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
                      const SizedBox(height: 4),
                      Text('${loyalty.referralCount} friends joined so far',
                          style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(10)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(loyalty.referralCode, style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1)),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: loyalty.referralCode));
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Referral code copied')));
                              },
                              child: const Icon(Icons.copy_rounded, size: 15, color: AppColors.primary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.card_giftcard_rounded, size: 40, color: AppColors.tertiary),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Available offers'),
          for (final offer in offers) ...[
            PromoOfferCard(
              offer: offer,
              onCopyCode: () {
                Clipboard.setData(ClipboardData(text: offer.code));
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Code "${offer.code}" copied')));
              },
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
