import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/widgets.dart';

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
    'common.continue' => messages.commonContinue,
    'common.cancel' => messages.commonCancel,
    'common.save' => messages.commonSave,
    'common.confirm' => messages.commonConfirm,
    'common.add' => messages.commonAdd,
    'common.done' => messages.commonDone,
    'login.welcome' => messages.loginWelcome,
    'login.subtitle' => messages.loginSubtitle,
    'login.identifierHint' => messages.loginIdentifierHint,
    'login.orContinueWith' => messages.loginOrContinueWith,
    'login.noAccount' => messages.loginNoAccount,
    'login.signUp' => messages.loginSignUp,
    'register.title' => messages.registerTitle,
    'register.subtitle' => messages.registerSubtitle,
    'register.fullName' => messages.registerFullName,
    'register.email' => messages.registerEmail,
    'register.phone' => messages.registerPhone,
    'register.createAccount' => messages.registerCreateAccount,
    'otp.title' => messages.otpTitle,
    'otp.verify' => messages.otpVerify,
    'otp.resend' => messages.otpResend,
    'maps.searchHint' => messages.mapsSearchHint,
    'maps.nearbySaved' => messages.mapsNearbySaved,
    'maps.liveGps' => messages.mapsLiveGps,
    'maps.paused' => messages.mapsPaused,
    'account.title' => messages.accountTitle,
    'account.wallet' => messages.accountWallet,
    'account.promotions' => messages.accountPromotions,
    'account.rideHistory' => messages.accountRideHistory,
    'account.notifications' => messages.accountNotifications,
    'account.safetyCenter' => messages.accountSafetyCenter,
    'account.support' => messages.accountSupport,
    'account.addressBook' => messages.accountAddressBook,
    'account.security' => messages.accountSecurity,
    'account.settings' => messages.accountSettings,
    'settings.title' => messages.settingsTitle,
    'settings.preferences' => messages.settingsPreferences,
    'settings.language' => messages.settingsLanguage,
    'settings.theme' => messages.settingsTheme,
    'settings.preferredVehicle' => messages.settingsPreferredVehicle,
    'settings.defaultPayment' => messages.settingsDefaultPayment,
    'settings.notifications' => messages.settingsNotifications,
    'settings.pushNotifications' => messages.settingsPushNotifications,
    'settings.promoNotifications' => messages.settingsPromoNotifications,
    'settings.privacyData' => messages.settingsPrivacyData,
    'settings.dataSharing' => messages.settingsDataSharing,
    'settings.exportData' => messages.settingsExportData,
    'settings.connectivity' => messages.settingsConnectivity,
    'settings.networkStatus' => messages.settingsNetworkStatus,
    'settings.account' => messages.settingsAccount,
    'settings.accessibility' => messages.settingsAccessibility,
    'settings.deleteAccount' => messages.settingsDeleteAccount,
    _ => key,
  };
}
