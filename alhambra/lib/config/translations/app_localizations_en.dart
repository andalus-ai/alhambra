// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Alhambra';

  @override
  String get appDescription => 'A modular workspace for building and using your tools.';

  @override
  String get languageSettingsTitle => 'Language';

  @override
  String get languageSettingsLabel => 'Application language';

  @override
  String get languageSettingsTooltip => 'Language settings';

  @override
  String get languageSettingsHelp => 'Choose System default to follow your device language. Choosing a language applies it immediately.';

  @override
  String get followSystemLanguage => 'System default';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageSettingsSaveError => 'Your language preference could not be saved. Please try again.';
}
