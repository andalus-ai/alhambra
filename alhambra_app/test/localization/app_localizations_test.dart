import 'package:alhambra/config/translations/app_localizations.dart';
import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('host application localization', () {
    test('provides the application name for every shipped locale', () async {
      for (final locale in AppLocalizations.supportedLocales) {
        final localizations = await AppLocalizations.delegate.load(locale);
        expect(localizations.appName, 'Alhambra');
        expect(localizations.appDescription, isNotEmpty);
      }
    });

    test('keeps the host locale policy aligned with generated catalogs', () {
      final config = AlhambraLocalizationConfig(
        supportedLocales: AppLocalizations.supportedLocales,
        fallbackLocale: const Locale('en'),
        delegates: AppLocalizations.localizationsDelegates,
      );

      expect(config.supportedLocales, AppLocalizations.supportedLocales);
      expect(config.resolve(const [Locale('id')]), const Locale('id'));
      expect(config.resolve(const [Locale('ar')]), const Locale('ar'));
      expect(config.resolve(const [Locale('fr')]), const Locale('en'));
    });
  });
}
