import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../providers/driver_matching_provider.dart';
import '../providers/observability_provider.dart';
import '../providers/rating_provider.dart';
import '../widgets/common/app_primary_button.dart';
import 'maps_location_screen.dart';

/// 2.17 Ratings & Feedback
/// Star rating, vehicle cleanliness / driving quality / professionalism /
/// safety tags, free-text comment, optional photo attachment.
class RatingScreen extends ConsumerWidget {
  const RatingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = PassengerLocalizations.of(context);
    final draft = ref.watch(ratingProvider);
    final notifier = ref.read(ratingProvider.notifier);
    final driver = ref.watch(rideMatchProvider).driver;
    final tags = draft.stars >= 4 ? positiveFeedbackTags : negativeFeedbackTags;

    if (draft.submitted) {
      return _ThankYouView(
        strings: strings,
        onDone: () => Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MapsLocationScreen()),
          (route) => false,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(strings.ratingTitle), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          Center(
            child: CircleAvatar(
              radius: 34,
              backgroundColor: AppColors.primary,
              child: Text(driver?.photoInitials ?? 'AS',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22)),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(strings.ratingPrompt(driver?.name ?? strings.rideMapDriver),
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final filled = i < draft.stars;
              return IconButton(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  notifier.setStars((i + 1).toDouble());
                },
                icon: Icon(
                  filled ? Icons.star_rounded : Icons.star_outline_rounded,
                  color: AppColors.warning,
                  size: 36,
                ),
              );
            }),
          ),
          if (draft.stars > 0) ...[
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: tags.map((tag) {
                final selected = draft.tags.contains(tag);
                return ChoiceChip(
                  label: Text(_feedbackTagLabel(tag, strings)),
                  selected: selected,
                  onSelected: (_) => notifier.toggleTag(tag),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            TextField(
              maxLines: 4,
              onChanged: notifier.setComment,
              decoration: InputDecoration(hintText: strings.ratingCommentHint),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.camera_alt_rounded, size: 16),
              label: Text(strings.ratingAttachPhoto),
            ),
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: strings.ratingSubmit,
              icon: Icons.check_rounded,
              onPressed: () {
                ref.read(analyticsServiceProvider).logRatingSubmitted(draft.stars);
                notifier.submit();
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _ThankYouView extends StatelessWidget {
  final VoidCallback onDone;
  final PassengerLocalizations strings;
  const _ThankYouView({required this.onDone, required this.strings});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite_rounded, color: AppColors.tertiary, size: 56),
              const SizedBox(height: 16),
              Text(strings.ratingThanksTitle, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              const SizedBox(height: 6),
              Text(
                strings.ratingThanksBody,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 28),
              AppPrimaryButton(label: strings.ratingBackHome, onPressed: onDone),
            ],
          ),
        ),
      ),
    );
  }
}

String _feedbackTagLabel(FeedbackTag tag, PassengerLocalizations strings) => switch (tag) {
  FeedbackTag.greatDriving => strings.ratingTagGreatDriving,
  FeedbackTag.cleanVehicle => strings.ratingTagCleanVehicle,
  FeedbackTag.friendly => strings.ratingTagFriendly,
  FeedbackTag.onTime => strings.ratingTagOnTime,
  FeedbackTag.safeRide => strings.ratingTagSafeRide,
  FeedbackTag.latePickup => strings.ratingTagLatePickup,
  FeedbackTag.unsafeDriving => strings.ratingTagUnsafeDriving,
  FeedbackTag.vehicleCleanliness => strings.ratingTagVehicleCleanliness,
  FeedbackTag.rudeBehavior => strings.ratingTagRudeBehavior,
  FeedbackTag.wrongRoute => strings.ratingTagWrongRoute,
};
