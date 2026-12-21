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
  final Set<String> _editedFields = <String>{};
  bool _restoreCompleted = false;
  bool _pendingPersistence = false;
  final Future<Map<String, dynamic>?> Function() _loadSettings;
  final Future<void> Function(Map<String, dynamic>) _saveSettings;

  SettingsNotifier({
    Future<Map<String, dynamic>?> Function()? loadSettings,
    Future<void> Function(Map<String, dynamic>)? saveSettings,
  })  : _loadSettings = loadSettings ?? (() => LocalStore.getJson(_settingsKey)),
        _saveSettings = saveSettings ?? ((value) => LocalStore.setJson(_settingsKey, value)),
        super(const AppSettings()) {
    _restore();
  }

  Future<void> _restore() async {
    try {
      final saved = await _loadSettings();
      if (saved == null) return;

      final current = state;
      state = AppSettings(
        notificationsEnabled: _editedFields.contains('notificationsEnabled')
            ? current.notificationsEnabled
            : saved['notificationsEnabled'] as bool? ?? true,
        promoNotificationsEnabled: _editedFields.contains('promoNotificationsEnabled')
            ? current.promoNotificationsEnabled
            : saved['promoNotificationsEnabled'] as bool? ?? true,
        darkMode: _editedFields.contains('darkMode')
            ? current.darkMode
            : saved['darkMode'] as bool? ?? false,
        language: _editedFields.contains('language')
            ? current.language
            : _normalizeStoredLanguage(saved['language']),
        defaultPaymentMethodId: _editedFields.contains('defaultPaymentMethodId')
            ? current.defaultPaymentMethodId
            : saved['defaultPaymentMethodId'] as String? ?? 'cash',
        preferredVehicleType: _editedFields.contains('preferredVehicleType')
            ? current.preferredVehicleType
            : saved['preferredVehicleType'] as String? ?? 'Economy',
        dataSharingEnabled: _editedFields.contains('dataSharingEnabled')
            ? current.dataSharingEnabled
            : saved['dataSharingEnabled'] as bool? ?? true,
      );
    } finally {
      _restoreCompleted = true;
      if (_pendingPersistence) _persistNow();
    }
  }

  void _persist() {
    if (!_restoreCompleted) {
      _pendingPersistence = true;
      return;
    }
    _persistNow();
  }

  void _persistNow() {
    _pendingPersistence = false;
    _saveSettings({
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
    _editedFields.add('notificationsEnabled');
    state = state.copyWith(notificationsEnabled: v);
    _persist();
  }

  void togglePromoNotifications(bool v) {
    _editedFields.add('promoNotificationsEnabled');
    state = state.copyWith(promoNotificationsEnabled: v);
    _persist();
  }

  void toggleDarkMode(bool v) {
    _editedFields.add('darkMode');
    state = state.copyWith(darkMode: v);
    _persist();
  }

  void setLanguage(String v) {
    _editedFields.add('language');
    state = state.copyWith(language: _normalizeStoredLanguage(v));
    _persist();
  }

  void setDefaultPaymentMethod(String v) {
    _editedFields.add('defaultPaymentMethodId');
    state = state.copyWith(defaultPaymentMethodId: v);
    _persist();
  }

  void setPreferredVehicleType(String v) {
    _editedFields.add('preferredVehicleType');
    state = state.copyWith(preferredVehicleType: v);
    _persist();
  }

  void toggleDataSharing(bool v) {
    _editedFields.add('dataSharingEnabled');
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
