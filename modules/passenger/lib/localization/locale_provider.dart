import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_strings.dart';

/// The app's currently selected language (2.21 Settings — Language).
/// A plain [StateProvider] is enough; no persistence layer needed beyond
/// what [SettingsNotifier] already does for the human-readable language
/// name — this provider is the source of truth for *which strings show*,
/// kept in sync with Settings in `settings_screen.dart`.
final localeProvider = StateProvider<AppLocale>((ref) => AppLocale.en);

/// Convenience so screens can write `ref.tr('login.welcome')` instead of
/// `translate(ref.watch(localeProvider), 'login.welcome')` everywhere.
extension LocalizationX on WidgetRef {
  String tr(String key) => translate(watch(localeProvider), key);
}
