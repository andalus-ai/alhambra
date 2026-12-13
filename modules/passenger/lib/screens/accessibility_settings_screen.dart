import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../providers/accessibility_provider.dart';
import '../widgets/settings/settings_widgets.dart';

/// 2.1/2.21 Accessibility settings — text size, contrast, motion,
/// screen-reader hints. Text scale is applied app-wide via a MediaQuery
/// override in [main.dart]-level widgets that opt in (see `PassengerApp`'s `builder`).
class AccessibilitySettingsScreen extends ConsumerWidget {
  const AccessibilitySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a11y = ref.watch(accessibilityProvider);
    final notifier = ref.read(accessibilityProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Accessibility')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          SettingsSection(
            title: 'Display',
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.format_size_rounded, size: 18, color: AppColors.primary),
                        const SizedBox(width: 10),
                        const Text('Text size', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                        const Spacer(),
                        Text('${(a11y.textScale * 100).round()}%',
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5, color: AppColors.textSecondary)),
                      ],
                    ),
                    Slider(
                      value: a11y.textScale,
                      min: 0.85,
                      max: 1.5,
                      divisions: 13,
                      activeColor: AppColors.primary,
                      onChanged: notifier.setTextScale,
                    ),
                    Text('Preview: The quick ride gets you there.',
                        style: TextStyle(fontSize: 13.5 * a11y.textScale, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
              SettingsTile(
                icon: Icons.contrast_rounded,
                title: 'High contrast',
                subtitle: 'Increase color contrast across the app',
                trailing: Switch.adaptive(value: a11y.highContrast, activeColor: AppColors.primary, onChanged: notifier.toggleHighContrast),
              ),
            ],
          ),
          SettingsSection(
            title: 'Motion & interaction',
            children: [
              SettingsTile(
                icon: Icons.motion_photos_off_rounded,
                title: 'Reduce motion',
                subtitle: 'Minimize animations and transitions',
                trailing: Switch.adaptive(value: a11y.reduceMotion, activeColor: AppColors.primary, onChanged: notifier.toggleReduceMotion),
              ),
              SettingsTile(
                icon: Icons.record_voice_over_rounded,
                title: 'Screen reader hints',
                subtitle: 'Add extra spoken context for VoiceOver/TalkBack',
                trailing: Switch.adaptive(
                    value: a11y.screenReaderHints, activeColor: AppColors.primary, onChanged: notifier.toggleScreenReaderHints),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
