// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appName => 'Alhambra';

  @override
  String get appDescription => 'Ruang kerja modular untuk membangun dan menggunakan perangkat kerja Anda.';

  @override
  String get languageSettingsTitle => 'Bahasa';

  @override
  String get languageSettingsLabel => 'Bahasa aplikasi';

  @override
  String get languageSettingsTooltip => 'Pengaturan bahasa';

  @override
  String get languageSettingsHelp => 'Pilih Ikuti bahasa perangkat untuk menggunakan bahasa sistem. Perubahan bahasa diterapkan langsung.';

  @override
  String get followSystemLanguage => 'Ikuti bahasa perangkat';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get languageArabic => 'العربية';

  @override
  String get languageSettingsSaveError => 'Preferensi bahasa tidak dapat disimpan. Silakan coba lagi.';
}
