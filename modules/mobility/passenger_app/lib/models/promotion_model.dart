/// A promo/coupon or personalized offer (2.16 Promotions & Rewards).
class PromoOffer {
  final String id;
  final String title;
  final String description;
  final String code;
  final DateTime expiresAt;
  final PromoOfferType type;

  const PromoOffer({
    required this.id,
    required this.title,
    required this.description,
    required this.code,
    required this.expiresAt,
    this.type = PromoOfferType.discount,
  });
}

enum PromoOfferType { discount, cashback, freeRide, seasonal }

/// Loyalty / membership state.
class LoyaltyState {
  final int points;
  final MembershipTier tier;
  final int pointsToNextTier;
  final String referralCode;
  final int referralCount;

  const LoyaltyState({
    required this.points,
    required this.tier,
    required this.pointsToNextTier,
    required this.referralCode,
    required this.referralCount,
  });
}

enum MembershipTier { bronze, silver, gold, platinum }

extension MembershipTierX on MembershipTier {
  String get label {
    switch (this) {
      case MembershipTier.bronze:
        return 'Bronze';
      case MembershipTier.silver:
        return 'Silver';
      case MembershipTier.gold:
        return 'Gold';
      case MembershipTier.platinum:
        return 'Platinum';
    }
  }
}
