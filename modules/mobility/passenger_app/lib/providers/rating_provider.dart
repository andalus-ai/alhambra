import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Stable feedback identifiers. Presentation labels belong to Passenger ARB.
enum FeedbackTag {
  greatDriving,
  cleanVehicle,
  friendly,
  onTime,
  safeRide,
  latePickup,
  unsafeDriving,
  vehicleCleanliness,
  rudeBehavior,
  wrongRoute,
}

/// Draft state for the post-ride rating & feedback form (2.17).
class RatingDraft {
  final double stars;
  final Set<FeedbackTag> tags;
  final String comment;
  final bool submitted;

  const RatingDraft({
    this.stars = 0,
    this.tags = const {},
    this.comment = '',
    this.submitted = false,
  });

  RatingDraft copyWith({
    double? stars,
    Set<FeedbackTag>? tags,
    String? comment,
    bool? submitted,
  }) {
    return RatingDraft(
      stars: stars ?? this.stars,
      tags: tags ?? this.tags,
      comment: comment ?? this.comment,
      submitted: submitted ?? this.submitted,
    );
  }
}

const List<FeedbackTag> positiveFeedbackTags = [
  FeedbackTag.greatDriving,
  FeedbackTag.cleanVehicle,
  FeedbackTag.friendly,
  FeedbackTag.onTime,
  FeedbackTag.safeRide,
];

const List<FeedbackTag> negativeFeedbackTags = [
  FeedbackTag.latePickup,
  FeedbackTag.unsafeDriving,
  FeedbackTag.vehicleCleanliness,
  FeedbackTag.rudeBehavior,
  FeedbackTag.wrongRoute,
];

class RatingNotifier extends StateNotifier<RatingDraft> {
  RatingNotifier() : super(const RatingDraft());

  void setStars(double stars) => state = state.copyWith(stars: stars);

  void toggleTag(FeedbackTag tag) {
    final tags = {...state.tags};
    tags.contains(tag) ? tags.remove(tag) : tags.add(tag);
    state = state.copyWith(tags: tags);
  }

  void setComment(String comment) => state = state.copyWith(comment: comment);

  void submit() => state = state.copyWith(submitted: true);
}

final ratingProvider = StateNotifierProvider.autoDispose<RatingNotifier, RatingDraft>((ref) {
  return RatingNotifier();
});
