import 'package:flutter/widgets.dart';

import 'locale_tag.dart';

/// Resolves a preferred locale against the locales actually shipped by a host.
class AlhambraLocaleResolver {
  const AlhambraLocaleResolver._();

  /// Resolves in preference order: exact tag, language+script, then language.
  ///
  /// The configured fallback must be among [supportedLocales]. If no
  /// preference matches, that fallback is returned deterministically.
  static Locale resolve({
    required Iterable<Locale> supportedLocales,
    required Iterable<Locale> preferredLocales,
    required Locale fallbackLocale,
  }) {
    final supported = supportedLocales
        .map(LocaleTag.fromLocale)
        .toList(growable: false);
    if (supported.isEmpty) {
      throw ArgumentError.value(
        supportedLocales,
        'supportedLocales',
        'At least one supported locale is required.',
      );
    }

    final fallback = LocaleTag.fromLocale(fallbackLocale);
    final fallbackIndex = supported.indexOf(fallback);
    if (fallbackIndex < 0) {
      throw ArgumentError.value(
        fallbackLocale,
        'fallbackLocale',
        'Fallback locale must be included in supportedLocales.',
      );
    }

    for (final preferredLocale in preferredLocales) {
      final preferred = LocaleTag.fromLocale(preferredLocale);

      final exactIndex = supported.indexOf(preferred);
      if (exactIndex >= 0) return supported[exactIndex].toLocale();

      final scriptMatches = supported
          .where(
            (candidate) =>
                candidate.hasSameLanguageAndScript(preferred) &&
                (preferred.script != null || candidate.script == null),
          )
          .toList(growable: false);
      if (scriptMatches.isNotEmpty) {
        final regionMatch = scriptMatches.where(
          (candidate) =>
              preferred.region != null &&
              candidate.region == preferred.region,
        );
        return (regionMatch.isNotEmpty
                ? regionMatch.first
                : scriptMatches.first)
            .toLocale();
      }

      final languageMatches = supported
          .where(
            (candidate) =>
                candidate.language == preferred.language &&
                candidate.script == null,
          )
          .toList(growable: false);
      if (languageMatches.isNotEmpty) {
        final regionMatch = languageMatches.where(
          (candidate) =>
              preferred.region != null &&
              candidate.region == preferred.region,
        );
        return (regionMatch.isNotEmpty
                ? regionMatch.first
                : languageMatches.first)
            .toLocale();
      }
    }

    return supported[fallbackIndex].toLocale();
  }
}
