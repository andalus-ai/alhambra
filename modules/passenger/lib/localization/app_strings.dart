import 'package:alhambra_localization/alhambra_localization.dart';

import 'passenger_localizations.dart';

/// Legacy language identity retained while Passenger consumers migrate.
enum AppLocale { en, id }

extension AppLocaleX on AppLocale {
  String get code => name;
  String get displayName => this == AppLocale.en ? 'English' : 'Bahasa Indonesia';

  Locale get locale => LocaleTag.parse(code).toLocale();

  static AppLocale fromStoredValue(String value) {
    return switch (value) {
      'id' || 'Bahasa Indonesia' => AppLocale.id,
      _ => AppLocale.en,
    };
  }
}

/// Compatibility adapter for existing `WidgetRef.tr(key)` call sites.
///
/// Values come from the module-owned generated ARB catalog. This key switch
/// is a temporary compatibility surface, not a second translation catalog.
String translate(AppLocale locale, String key) {
  final messages = locale == AppLocale.id
      ? PassengerLocalizationsId()
      : PassengerLocalizationsEn();
  return switch (key) {
    'common.continue' => messages.common.continue,
    'common.cancel' => messages.common.cancel,
    'common.save' => messages.common.save,
    'common.confirm' => messages.common.confirm,
    'common.add' => messages.common.add,
    'common.done' => messages.common.done,
    'login.welcome' => messages.login.welcome,
    'login.subtitle' => messages.login.subtitle,
    'login.identifierHint' => messages.login.identifierHint,
    'login.orContinueWith' => messages.login.orContinueWith,
    'login.noAccount' => messages.login.noAccount,
    'login.signUp' => messages.login.signUp,
    'register.title' => messages.register.title,
    'register.subtitle' => messages.register.subtitle,
    'register.fullName' => messages.register.fullName,
    'register.email' => messages.register.email,
    'register.phone' => messages.register.phone,
    'register.createAccount' => messages.register.createAccount,
    'otp.title' => messages.otp.title,
    'otp.verify' => messages.otp.verify,
    'otp.resend' => messages.otp.resend,
    'maps.searchHint' => messages.maps.searchHint,
    'maps.nearbySaved' => messages.maps.nearbySaved,
    'maps.liveGps' => messages.maps.liveGps,
    'maps.paused' => messages.maps.paused,
    'account.title' => messages.account.title,
    'account.wallet' => messages.account.wallet,
    'account.promotions' => messages.account.promotions,
    'account.rideHistory' => messages.account.rideHistory,
    'account.notifications' => messages.account.notifications,
    'account.safetyCenter' => messages.account.safetyCenter,
    'account.support' => messages.account.support,
    'account.addressBook' => messages.account.addressBook,
    'account.security' => messages.account.security,
    'account.settings' => messages.account.settings,
    'settings.title' => messages.settings.title,
    'settings.preferences' => messages.settings.preferences,
    'settings.language' => messages.settings.language,
    'settings.theme' => messages.settings.theme,
    'settings.preferredVehicle' => messages.settings.preferredVehicle,
    'settings.defaultPayment' => messages.settings.defaultPayment,
    'settings.notifications' => messages.settings.notifications,
    'settings.pushNotifications' => messages.settings.pushNotifications,
    'settings.promoNotifications' => messages.settings.promoNotifications,
    'settings.privacyData' => messages.settings.privacyData,
    'settings.dataSharing' => messages.settings.dataSharing,
    'settings.exportData' => messages.settings.exportData,
    'settings.connectivity' => messages.settings.connectivity,
    'settings.networkStatus' => messages.settings.networkStatus,
    'settings.account' => messages.settings.account,
    'settings.accessibility' => messages.settings.accessibility,
    'settings.deleteAccount' => messages.settings.deleteAccount,
    _ => key,
  };
}
