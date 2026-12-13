import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Draft state for the post-ride rating & feedback form (2.17).
class RatingDraft {
  final double stars;
  final Set<String> tags;
  final String comment;
  final bool submitted;

  const RatingDraft({this.stars = 0, this.tags = const {}, this.comment = '', this.submitted = false});

  RatingDraft copyWith({double? stars, Set<String>? tags, String? comment, bool? submitted}) {
    return RatingDraft(
      stars: stars ?? this.stars,
      tags: tags ?? this.tags,
      comment: comment ?? this.comment,
      submitted: submitted ?? this.submitted,
    );
  }
}

const List<String> positiveFeedbackTags = [
  'Great driving',
  'Clean vehicle',
  'Friendly',
  'On time',
  'Safe ride',
];

const List<String> negativeFeedbackTags = [
  'Late pickup',
  'Unsafe driving',
  'Vehicle cleanliness',
  'Rude behavior',
  'Wrong route',
];

class RatingNotifier extends StateNotifier<RatingDraft> {
  RatingNotifier() : super(const RatingDraft());

  void setStars(double stars) => state = state.copyWith(stars: stars);

  void toggleTag(String tag) {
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
