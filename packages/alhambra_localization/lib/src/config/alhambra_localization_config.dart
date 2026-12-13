import 'package:flutter/widgets.dart';

import '../locale/locale_resolver.dart';

/// Immutable localization inputs for a Flutter application host.
///
/// The host supplies its generated delegates and owns persistence and locale
/// preference precedence. This object does not create global mutable state.
class AlhambraLocalizationConfig {
  AlhambraLocalizationConfig({
    required Iterable<Locale> supportedLocales,
    required this.fallbackLocale,
    Iterable<LocalizationsDelegate<dynamic>> delegates =
        const <LocalizationsDelegate<dynamic>>[],
  })  : supportedLocales = List.unmodifiable(supportedLocales),
        delegates = List.unmodifiable(delegates) {
    if (this.supportedLocales.isEmpty) {
      throw ArgumentError.value(
        supportedLocales,
        'supportedLocales',
        'At least one supported locale is required.',
      );
    }
    if (!this.supportedLocales.contains(fallbackLocale)) {
      throw ArgumentError.value(
        fallbackLocale,
        'fallbackLocale',
        'Fallback locale must be included in supportedLocales.',
      );
    }
  }

  final List<Locale> supportedLocales;
  final Locale fallbackLocale;
  final List<LocalizationsDelegate<dynamic>> delegates;

  /// Suitable for [WidgetsApp.localeListResolutionCallback].
  Locale resolve(List<Locale>? preferredLocales) {
    return AlhambraLocaleResolver.resolve(
      supportedLocales: supportedLocales,
      preferredLocales: preferredLocales ?? const <Locale>[],
      fallbackLocale: fallbackLocale,
    );
  }
}
