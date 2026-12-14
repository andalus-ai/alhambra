import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/storage/local_store.dart';
import '../models/support_notification_settings_model.dart';

const _settingsKey = 'app_settings';

String _normalizeStoredLanguage(Object? value) {
  return switch (value) {
    'id' || 'Bahasa Indonesia' => 'id',
    _ => 'en',
  };
}

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier() : super(const AppSettings()) {
    _restore();
  }

  Future<void> _restore() async {
    final saved = await LocalStore.getJson(_settingsKey);
    if (saved == null) return;
    state = AppSettings(
      notificationsEnabled: saved['notificationsEnabled'] as bool? ?? true,
      promoNotificationsEnabled: saved['promoNotificationsEnabled'] as bool? ?? true,
      darkMode: saved['darkMode'] as bool? ?? false,
      language: _normalizeStoredLanguage(saved['language']),
      defaultPaymentMethodId: saved['defaultPaymentMethodId'] as String? ?? 'cash',
      preferredVehicleType: saved['preferredVehicleType'] as String? ?? 'Economy',
      dataSharingEnabled: saved['dataSharingEnabled'] as bool? ?? true,
    );
  }

  void _persist() {
    LocalStore.setJson(_settingsKey, {
      'notificationsEnabled': state.notificationsEnabled,
      'promoNotificationsEnabled': state.promoNotificationsEnabled,
      'darkMode': state.darkMode,
      'language': state.language,
      'defaultPaymentMethodId': state.defaultPaymentMethodId,
      'preferredVehicleType': state.preferredVehicleType,
      'dataSharingEnabled': state.dataSharingEnabled,
    });
  }

  void toggleNotifications(bool v) {
    state = state.copyWith(notificationsEnabled: v);
    _persist();
  }

  void togglePromoNotifications(bool v) {
    state = state.copyWith(promoNotificationsEnabled: v);
    _persist();
  }

  void toggleDarkMode(bool v) {
    state = state.copyWith(darkMode: v);
    _persist();
  }

  void setLanguage(String v) {
    state = state.copyWith(language: _normalizeStoredLanguage(v));
    _persist();
  }

  void setDefaultPaymentMethod(String v) {
    state = state.copyWith(defaultPaymentMethodId: v);
    _persist();
  }

  void setPreferredVehicleType(String v) {
    state = state.copyWith(preferredVehicleType: v);
    _persist();
  }

  void toggleDataSharing(bool v) {
    state = state.copyWith(dataSharingEnabled: v);
    _persist();
  }
}

final settingsProvider = StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier();
});

/// 2.22 Offline & Connectivity
/// Simple connectivity flag other widgets can watch to show an offline
/// banner / disable network-dependent actions. In production this would be
/// backed by `connectivity_plus`; here it's a manually toggleable provider
/// (e.g. surfaced via a debug switch in Settings) so the app is demonstrable
/// without a real network dependency.
final isOnlineProvider = StateProvider<bool>((ref) => true);
