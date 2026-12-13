import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/constants/app_colors.dart';
import '../localization/app_strings.dart';
import '../localization/locale_provider.dart';
import '../providers/ride_options_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/sync_queue_provider.dart';
import '../providers/wallet_provider.dart';
import '../widgets/settings/settings_widgets.dart';
import 'accessibility_settings_screen.dart';

/// 2.21 Settings
/// Notification preferences, privacy controls, language, theme, default
/// payment method, preferred vehicle type, data export, account deletion.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);
    final isOnline = ref.watch(isOnlineProvider);
    final pendingSync = ref.watch(pendingSyncCountProvider);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(ref.tr('settings.title'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          SettingsSection(
            title: ref.tr('settings.preferences'),
            children: [
              SettingsTile(
                icon: Icons.language_rounded,
                title: ref.tr('settings.language'),
                subtitle: locale.displayName,
                onTap: () => _showLanguagePicker(context, ref),
              ),
              SettingsTile(
                icon: Icons.dark_mode_rounded,
                title: ref.tr('settings.theme'),
                subtitle: settings.darkMode ? 'Dark' : 'Light',
                trailing: Switch.adaptive(value: settings.darkMode, activeColor: AppColors.primary, onChanged: notifier.toggleDarkMode),
              ),
              SettingsTile(
                icon: Icons.directions_car_filled_rounded,
                title: ref.tr('settings.preferredVehicle'),
                subtitle: settings.preferredVehicleType,
                onTap: () => _showVehicleTypePicker(context, ref),
              ),
              SettingsTile(
                icon: Icons.payments_rounded,
                title: ref.tr('settings.defaultPayment'),
                subtitle: _paymentLabel(ref, settings.defaultPaymentMethodId),
                onTap: () => _showPaymentMethodPicker(context, ref),
              ),
            ],
          ),
          SettingsSection(
            title: ref.tr('settings.notifications'),
            children: [
              SettingsTile(
                icon: Icons.notifications_active_rounded,
                title: ref.tr('settings.pushNotifications'),
                subtitle: 'Ride updates, driver arrival, receipts',
                trailing: Switch.adaptive(value: settings.notificationsEnabled, activeColor: AppColors.primary, onChanged: notifier.toggleNotifications),
              ),
              SettingsTile(
                icon: Icons.local_offer_rounded,
                title: ref.tr('settings.promoNotifications'),
                subtitle: 'Offers, campaigns, referral updates',
                trailing: Switch.adaptive(value: settings.promoNotificationsEnabled, activeColor: AppColors.primary, onChanged: notifier.togglePromoNotifications),
              ),
            ],
          ),
          SettingsSection(
            title: ref.tr('settings.privacyData'),
            children: [
              SettingsTile(
                icon: Icons.privacy_tip_rounded,
                title: ref.tr('settings.dataSharing'),
                subtitle: 'Share trip data to improve service quality',
                trailing: Switch.adaptive(value: settings.dataSharingEnabled, activeColor: AppColors.primary, onChanged: notifier.toggleDataSharing),
              ),
              SettingsTile(
                icon: Icons.download_for_offline_rounded,
                title: ref.tr('settings.exportData'),
                subtitle: 'Download an archive of your account data',
                onTap: () => ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('Data export requested — check your email soon'))),
              ),
            ],
          ),
          SettingsSection(
            title: ref.tr('settings.connectivity'),
            children: [
              SettingsTile(
                icon: Icons.wifi_rounded,
                title: ref.tr('settings.networkStatus'),
                subtitle: isOnline
                    ? 'Online — live tracking active'
                    : pendingSync > 0
                        ? 'Offline — $pendingSync action${pendingSync == 1 ? '' : 's'} queued to sync'
                        : 'Offline — using cached data',
                trailing: Switch.adaptive(
                  value: isOnline,
                  activeColor: AppColors.primary,
                  onChanged: (v) => ref.read(isOnlineProvider.notifier).state = v,
                ),
              ),
              if (pendingSync > 0)
                SettingsTile(
                  icon: Icons.sync_rounded,
                  title: 'Pending sync',
                  subtitle: '$pendingSync queued action${pendingSync == 1 ? '' : 's'} — go online to complete ${pendingSync == 1 ? 'it' : 'them'}',
                  trailing: const SizedBox.shrink(),
                ),
            ],
          ),
          SettingsSection(
            title: 'Deep links',
            children: [
              SettingsTile(
                icon: Icons.local_offer_rounded,
                title: 'Open a shared promo link',
                subtitle: 'Simulates passengerapp://promo/RIDE20',
                onTap: () => context.push('/promo/RIDE20'),
              ),
              SettingsTile(
                icon: Icons.support_agent_rounded,
                title: 'Open a support link',
                subtitle: 'Simulates passengerapp://support',
                onTap: () => context.push('/support'),
              ),
              SettingsTile(
                icon: Icons.receipt_long_rounded,
                title: 'Open a trip receipt link',
                subtitle: 'Simulates passengerapp://trip/trip_1',
                onTap: () => context.push('/trip/trip_1'),
              ),
            ],
          ),
          SettingsSection(
            title: ref.tr('settings.account'),
            children: [
              SettingsTile(
                icon: Icons.accessibility_new_rounded,
                title: ref.tr('settings.accessibility'),
                subtitle: 'Screen reader, text size, contrast',
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccessibilitySettingsScreen())),
              ),
              SettingsTile(
                icon: Icons.delete_forever_rounded,
                title: ref.tr('settings.deleteAccount'),
                subtitle: 'Permanently remove your account and data',
                onTap: () => _confirmDelete(context),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _showLanguagePicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final locale in AppLocale.values)
                ListTile(
                  title: Text(locale.displayName, style: const TextStyle(fontWeight: FontWeight.w600)),
                  trailing: ref.watch(localeProvider) == locale
                      ? const Icon(Icons.check_rounded, color: AppColors.primary)
                      : null,
                  onTap: () {
                    // Drives both what actually renders (localeProvider) and
                    // the human-readable label persisted in AppSettings.
                    ref.read(localeProvider.notifier).state = locale;
                    ref.read(settingsProvider.notifier).setLanguage(locale.displayName);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _paymentLabel(WidgetRef ref, String id) {
    final methods = ref.read(paymentMethodsProvider);
    final match = methods.where((m) => m.id == id);
    return match.isNotEmpty ? match.first.label : 'Cash';
  }

  void _showVehicleTypePicker(BuildContext context, WidgetRef ref) {
    final options = ref.read(rideOptionsCatalogProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in options)
                ListTile(
                  leading: Icon(option.icon, color: AppColors.primary),
                  title: Text(option.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(option.description, style: const TextStyle(fontSize: 11.5)),
                  onTap: () {
                    ref.read(settingsProvider.notifier).setPreferredVehicleType(option.name);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPaymentMethodPicker(BuildContext context, WidgetRef ref) {
    final methods = ref.read(paymentMethodsProvider);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final m in methods)
                ListTile(
                  title: Text(m.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(m.subtitle, style: const TextStyle(fontSize: 11.5)),
                  onTap: () {
                    ref.read(settingsProvider.notifier).setDefaultPaymentMethod(m.id);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete your account?'),
        content: const Text('This action is permanent and will remove all your ride history, wallet balance, and saved data.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
