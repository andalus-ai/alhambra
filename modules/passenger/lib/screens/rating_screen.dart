import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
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
    final draft = ref.watch(ratingProvider);
    final notifier = ref.read(ratingProvider.notifier);
    final driver = ref.watch(rideMatchProvider).driver;
    final tags = draft.stars >= 4 ? positiveFeedbackTags : negativeFeedbackTags;

    if (draft.submitted) {
      return _ThankYouView(
        onDone: () => Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MapsLocationScreen()),
          (route) => false,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Rate your trip'), automaticallyImplyLeading: false),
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
            child: Text('How was your trip with ${driver?.name ?? 'your driver'}?',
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
                  label: Text(tag),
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
              decoration: const InputDecoration(hintText: 'Tell us more about your experience (optional)'),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () {},
              icon: const Icon(Icons.camera_alt_rounded, size: 16),
              label: const Text('Attach a photo'),
            ),
            const SizedBox(height: 24),
            AppPrimaryButton(
              label: 'Submit rating',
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
  const _ThankYouView({required this.onDone});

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
              const Text('Thanks for your feedback!', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18)),
              const SizedBox(height: 6),
              const Text(
                'Your rating helps us keep every ride safe and comfortable.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
              const SizedBox(height: 28),
              AppPrimaryButton(label: 'Back to home', onPressed: onDone),
            ],
          ),
        ),
      ),
    );
  }
}
