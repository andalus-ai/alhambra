// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'Alhambra';

  @override
  String get appDescription => 'مساحة عمل معيارية لبناء أدواتك واستخدامها.';

  @override
  String get languageSettingsTitle => 'اللغة';

  @override
  String get languageSettingsLabel => 'لغة التطبيق';

  @override
  String get languageSettingsTooltip => 'إعدادات اللغة';

  @override
  String get languageSettingsHelp => 'اختر لغة النظام لاستخدام لغة جهازك. يتم تطبيق اختيار اللغة فوراً.';

  @override
  String get followSystemLanguage => 'لغة النظام';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageSettingsSaveError => 'تعذر حفظ تفضيل اللغة. يرجى المحاولة مرة أخرى.';
}
