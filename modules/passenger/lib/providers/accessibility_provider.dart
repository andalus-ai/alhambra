import 'package:flutter_riverpod/flutter_riverpod.dart';

/// App-wide accessibility preferences (referenced by 2.1 Account & Identity
/// and 2.21 Settings). Kept separate from [AppSettings] since these are
/// display/interaction accommodations rather than account preferences.
class AccessibilitySettings {
  final double textScale;
  final bool highContrast;
  final bool reduceMotion;
  final bool screenReaderHints;

  const AccessibilitySettings({
    this.textScale = 1.0,
    this.highContrast = false,
    this.reduceMotion = false,
    this.screenReaderHints = false,
  });

  AccessibilitySettings copyWith({
    double? textScale,
    bool? highContrast,
    bool? reduceMotion,
    bool? screenReaderHints,
  }) {
    return AccessibilitySettings(
      textScale: textScale ?? this.textScale,
      highContrast: highContrast ?? this.highContrast,
      reduceMotion: reduceMotion ?? this.reduceMotion,
      screenReaderHints: screenReaderHints ?? this.screenReaderHints,
    );
  }
}

class AccessibilityNotifier extends StateNotifier<AccessibilitySettings> {
  AccessibilityNotifier() : super(const AccessibilitySettings());

  void setTextScale(double scale) => state = state.copyWith(textScale: scale);
  void toggleHighContrast(bool v) => state = state.copyWith(highContrast: v);
  void toggleReduceMotion(bool v) => state = state.copyWith(reduceMotion: v);
  void toggleScreenReaderHints(bool v) => state = state.copyWith(screenReaderHints: v);
}

final accessibilityProvider = StateNotifierProvider<AccessibilityNotifier, AccessibilitySettings>((ref) {
  return AccessibilityNotifier();
});
