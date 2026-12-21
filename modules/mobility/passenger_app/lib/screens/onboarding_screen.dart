import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_colors.dart';
import '../core/storage/local_store.dart';
import '../widgets/common/app_primary_button.dart';

class _OnboardingPage {
  final IconData icon;
  final String title;
  final String description;
  const _OnboardingPage({required this.icon, required this.title, required this.description});
}

const _pages = [
  _OnboardingPage(
    icon: Icons.map_rounded,
    title: 'Get there your way',
    description: 'Search anywhere, drop a pin, or pick from your saved places to plan your route in seconds.',
  ),
  _OnboardingPage(
    icon: Icons.directions_car_filled_rounded,
    title: 'Choose your ride',
    description: 'Economy, premium, XL, electric, or accessible — see live fares and ETAs before you book.',
  ),
  _OnboardingPage(
    icon: Icons.shield_rounded,
    title: 'Ride with confidence',
    description: 'Share your trip, verify your driver with a PIN, and reach an SOS button in one tap.',
  ),
];

/// Shown once on first launch, before Login — a common real-app pattern the
/// project didn't have yet. Gated by a persisted flag so it never shows
/// again after the first completion (see `has_seen_onboarding` in
/// `lib/core/routing/app_router.dart`'s redirect logic).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  Future<void> _finish() async {
    await LocalStore.setBool('has_seen_onboarding', true);
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _index == _pages.length - 1;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: TextButton(
                onPressed: _finish,
                child: const Text('Skip', style: TextStyle(color: AppColors.textSecondary, fontWeight: FontWeight.w700)),
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _pages.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (context, i) {
                  final page = _pages[i];
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 140,
                          height: 140,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: AppColors.heroGradient),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(page.icon, color: Colors.white, size: 62),
                        ),
                        const SizedBox(height: 36),
                        Text(page.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        Text(
                          page.description,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.5),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_pages.length, (i) {
                final active = i == _index;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: active ? 22 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: active ? AppColors.primary : AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: AppPrimaryButton(
                label: isLast ? 'Get started' : 'Next',
                icon: isLast ? Icons.check_rounded : Icons.arrow_forward_rounded,
                onPressed: isLast
                    ? _finish
                    : () => _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
