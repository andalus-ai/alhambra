import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const supported = <Locale>[
    Locale('en'),
    Locale.fromSubtags(languageCode: 'id', countryCode: 'ID'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
  ];

  group('AlhambraLocaleResolver', () {
    test('prefers exact regional match', () {
      final result = AlhambraLocaleResolver.resolve(
        supportedLocales: supported,
        preferredLocales: const [
          Locale.fromSubtags(languageCode: 'id', countryCode: 'ID'),
        ],
        fallbackLocale: const Locale('en'),
      );
      expect(LocaleTag.fromLocale(result).value, 'id-ID');
    });

    test('preserves script when falling back from region', () {
      final result = AlhambraLocaleResolver.resolve(
        supportedLocales: supported,
        preferredLocales: const [
          Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hant',
            countryCode: 'HK',
          ),
        ],
        fallbackLocale: const Locale('en'),
      );
      expect(LocaleTag.fromLocale(result).value, 'zh-Hant');
    });

    test('does not collapse script-specific Chinese locales', () {
      final result = AlhambraLocaleResolver.resolve(
        supportedLocales: supported,
        preferredLocales: const [
          Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
        ],
        fallbackLocale: const Locale('en'),
      );
      expect(LocaleTag.fromLocale(result).value, 'zh-Hant');
    });

    test('uses configured fallback when no preference matches', () {
      final result = AlhambraLocaleResolver.resolve(
        supportedLocales: supported,
        preferredLocales: const [Locale('fr')],
        fallbackLocale: const Locale('en'),
      );
      expect(LocaleTag.fromLocale(result).value, 'en');
    });

    test('requires fallback to be supported', () {
      expect(
        () => AlhambraLocaleResolver.resolve(
          supportedLocales: supported,
          preferredLocales: const [],
          fallbackLocale: const Locale('fr'),
        ),
        throwsArgumentError,
      );
    });
  });
}
