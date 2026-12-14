import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app_strings.dart';

/// Compatibility state for existing Passenger screens. The app host maps
/// this selection to MaterialApp.locale; persistence remains in Settings.
final localeProvider = StateProvider<AppLocale>((ref) => AppLocale.en);

/// Deprecated compatibility accessor. New UI should use
/// PassengerLocalizations.of(context) so localization is context-scoped.
extension LocalizationX on WidgetRef {
  String tr(String key) => translate(watch(localeProvider), key);
}
