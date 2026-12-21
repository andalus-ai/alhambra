import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/auth_model.dart';
import '../providers/auth_provider.dart';
import '../providers/biometric_provider.dart';
import '../widgets/auth/auth_widgets.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/skeleton_loader.dart';
import '../widgets/settings/settings_widgets.dart';

/// 2.1 Account & Identity — Security
/// Password/PIN management, MFA toggle, device management, session
/// management, account deletion.
class AccountSecurityScreen extends ConsumerWidget {
  const AccountSecurityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final notifier = ref.read(authProvider.notifier);
    final devices = ref.watch(deviceSessionsProvider);
    final biometricSupportedAsync = ref.watch(biometricSupportedProvider);
    final biometricEnabled = ref.watch(biometricEnabledProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Account & Security')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          SettingsSection(
            title: 'Login & security',
            children: [
              SettingsTile(
                icon: Icons.lock_rounded,
                title: 'Change password',
                subtitle: 'Last changed 3 months ago',
                onTap: () => _showChangePasswordSheet(context, ref),
              ),
              SettingsTile(
                icon: Icons.pin_rounded,
                title: 'Change PIN',
                subtitle: 'Used to unlock the app quickly',
                onTap: () => _showChangePasswordSheet(context, ref, isPin: true),
              ),
              SettingsTile(
                icon: Icons.verified_user_rounded,
                title: 'Two-factor authentication',
                subtitle: auth.mfaEnabled ? 'Enabled' : 'Add an extra layer of security',
                trailing: Switch.adaptive(value: auth.mfaEnabled, activeColor: AppColors.primary, onChanged: notifier.toggleMfa),
              ),
              biometricSupportedAsync.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (supported) {
                  if (!supported) return const SizedBox.shrink();
                  return SettingsTile(
                    icon: Icons.fingerprint_rounded,
                    title: 'Biometric login',
                    subtitle: biometricEnabled ? 'Face ID / fingerprint unlock enabled' : 'Use Face ID or fingerprint to sign in faster',
                    trailing: Switch.adaptive(
                      value: biometricEnabled,
                      activeColor: AppColors.primary,
                      onChanged: (v) async {
                        if (v) {
                          final confirmed = await ref.read(biometricServiceProvider).authenticate(
                                reason: 'Confirm to enable biometric login',
                              );
                          if (!confirmed) return;
                        }
                        await ref.read(biometricEnabledProvider.notifier).setEnabled(v);
                      },
                    ),
                  );
                },
              ),
            ],
          ),
          SettingsSection(
            title: 'Active sessions',
            children: [
              devices.when(
                loading: () => const SkeletonList(count: 3),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text('Could not load sessions', style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
                ),
                data: (list) => Column(
                  children: [
                    for (final d in list)
                      SettingsTile(
                        icon: d.isCurrent ? Icons.smartphone_rounded : Icons.devices_other_rounded,
                        title: d.deviceName,
                        subtitle: '${d.location} · ${d.isCurrent ? 'This device' : _relativeTime(d.lastActive)}',
                        trailing: d.isCurrent
                            ? const StatusChip(label: 'Active', color: AppColors.success)
                            : TextButton(
                                onPressed: () async {
                                  await ref.read(authRepositoryProvider).revokeDevice(d.id);
                                  ref.invalidate(deviceSessionsProvider);
                                  if (context.mounted) {
                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(SnackBar(content: Text('Signed out of ${d.deviceName}')));
                                  }
                                },
                                child: const Text('Log out', style: TextStyle(color: AppColors.danger, fontSize: 12)),
                              ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          SettingsSection(
            title: 'Danger zone',
            children: [
              SettingsTile(
                icon: Icons.logout_rounded,
                title: 'Log out',
                onTap: () async {
                  await notifier.logout();
                  if (context.mounted) {
                    // AccountSecurityScreen (and everything above it —
                    // AccountMenuScreen, MapsLocationScreen's imperative
                    // pushes) sits on top of the '/' GoRoute page. Clear that
                    // stack; flipping `isAuthenticated` above already
                    // notifies GoRouter's `refreshListenable`, which sends
                    // the passenger to '/login' on its own.
                    Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
                  }
                },
              ),
              SettingsTile(
                icon: Icons.delete_forever_rounded,
                title: 'Delete account',
                subtitle: 'Permanently remove your account and data',
                onTap: () => _confirmDelete(context, ref),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inDays < 1) return 'Today';
    return '${diff.inDays}d ago';
  }

  void _showChangePasswordSheet(BuildContext context, WidgetRef ref, {bool isPin = false}) {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isPin ? 'Change PIN' : 'Change password', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 16),
            AuthTextField(
              label: isPin ? 'Current PIN' : 'Current password',
              hint: '••••••••',
              controller: currentController,
              obscureText: true,
              icon: Icons.lock_outline_rounded,
            ),
            const SizedBox(height: 14),
            AuthTextField(
              label: isPin ? 'New PIN' : 'New password',
              hint: '••••••••',
              controller: newController,
              obscureText: true,
              icon: Icons.lock_rounded,
            ),
            const SizedBox(height: 18),
            AppPrimaryButton(
              label: 'Save changes',
              onPressed: () {
                ref.read(authProvider.notifier).changePassword(currentController.text, newController.text);
                Navigator.of(sheetContext).pop();
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(isPin ? 'PIN updated' : 'Password updated')));
              },
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(BuildContext context, WidgetRef ref) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete your account?'),
        content: const Text('This permanently removes your profile, ride history, and wallet balance. This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await ref.read(authProvider.notifier).deleteAccount();
              if (context.mounted) {
                Navigator.of(context, rootNavigator: true).popUntil((route) => route.isFirst);
              }
            },
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

/// Tiny reusable status chip (kept local since it's only used for session
/// state here — a lighter-weight variant of [StatusPill]).
class StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const StatusChip({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
      child: Text(label, style: TextStyle(color: color, fontSize: 10.5, fontWeight: FontWeight.w800)),
    );
  }
}
