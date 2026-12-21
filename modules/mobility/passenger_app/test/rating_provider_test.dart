import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/providers/rating_provider.dart';

void main() {
  group('Rating feedback identifiers', () {
    test('positive and negative choices use stable identifiers', () {
      expect(
        positiveFeedbackTags,
        const [
          FeedbackTag.greatDriving,
          FeedbackTag.cleanVehicle,
          FeedbackTag.friendly,
          FeedbackTag.onTime,
          FeedbackTag.safeRide,
        ],
      );
      expect(
        negativeFeedbackTags,
        const [
          FeedbackTag.latePickup,
          FeedbackTag.unsafeDriving,
          FeedbackTag.vehicleCleanliness,
          FeedbackTag.rudeBehavior,
          FeedbackTag.wrongRoute,
        ],
      );
    });

    test('rating draft toggles enum tags without translated labels', () {
      final notifier = RatingNotifier();
      notifier.toggleTag(FeedbackTag.greatDriving);
      expect(notifier.state.tags, {FeedbackTag.greatDriving});

      notifier.toggleTag(FeedbackTag.greatDriving);
      expect(notifier.state.tags, isEmpty);

      notifier.setStars(5);
      notifier.setComment('Great experience');
      notifier.submit();

      expect(notifier.state.stars, 5);
      expect(notifier.state.comment, 'Great experience');
      expect(notifier.state.submitted, isTrue);
      notifier.dispose();
    });
  });
}
