import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/promotion_model.dart';

final promoOffersProvider = Provider<List<PromoOffer>>((ref) {
  final now = DateTime.now();
  return [
    PromoOffer(
      id: 'p1',
      title: '20% off your next ride',
      description: 'Valid on Economy and Premium tiers',
      code: 'RIDE20',
      expiresAt: now.add(const Duration(days: 5)),
      type: PromoOfferType.discount,
    ),
    PromoOffer(
      id: 'p2',
      title: 'Free ride up to Rp 25.000',
      description: 'For your first trip this month',
      code: 'FREETRIP',
      expiresAt: now.add(const Duration(days: 12)),
      type: PromoOfferType.freeRide,
    ),
    PromoOffer(
      id: 'p3',
      title: '10% cashback to wallet',
      description: 'On rides above Rp 50.000',
      code: 'CASH10',
      expiresAt: now.add(const Duration(days: 2)),
      type: PromoOfferType.cashback,
    ),
    PromoOffer(
      id: 'p4',
      title: 'Weekend getaway special',
      description: 'Flat fare intercity trips this weekend',
      code: 'WEEKEND',
      expiresAt: now.add(const Duration(days: 3)),
      type: PromoOfferType.seasonal,
    ),
  ];
});

final loyaltyStateProvider = Provider<LoyaltyState>((ref) {
  return const LoyaltyState(
    points: 2340,
    tier: MembershipTier.gold,
    pointsToNextTier: 660,
    referralCode: 'BANJAR2026',
    referralCount: 7,
  );
});
