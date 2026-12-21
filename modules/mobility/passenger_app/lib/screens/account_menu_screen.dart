import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../localization/passenger_localizations.dart';
import '../providers/notifications_provider.dart';
import '../providers/profile_provider.dart';
import '../providers/wallet_provider.dart';
import 'account_security_screen.dart';
import 'address_book_screen.dart';
import 'notifications_screen.dart';
import 'profile_screen.dart';
import 'promotions_screen.dart';
import 'ride_history_screen.dart';
import 'safety_center_screen.dart';
import 'settings_screen.dart';
import 'support_screen.dart';
import 'wallet_screen.dart';

/// Account hub tying together the "account-level" modules that sit outside
/// the linear booking flow: Wallet (2.15), Promotions (2.16), Ride History
/// (2.18), Support (2.19), Notifications (2.20), Settings (2.21), plus a
/// shortcut into the Safety Center (2.12).
class AccountMenuScreen extends ConsumerWidget {
  const AccountMenuScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = PassengerLocalizations.of(context)!;
    final walletBalance = ref.watch(walletProvider).balance;
    final unreadCount = ref.watch(unreadNotificationsCountProvider);
    final profile = ref.watch(profileProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(l10n.accountTitle)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: AppColors.heroGradient),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white24,
                    child: Text(profile.initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 18)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(profile.fullName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                        const SizedBox(height: 3),
                        Text(profile.email, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: Colors.white),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              _MenuCard(
                icon: Icons.account_balance_wallet_rounded,
                label: l10n.accountWallet,
                caption: 'Rp ${walletBalance.toStringAsFixed(0)}',
                color: AppColors.primary,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const WalletScreen())),
              ),
              _MenuCard(
                icon: Icons.local_offer_rounded,
                label: l10n.accountPromotions,
                caption: 'Offers & rewards',
                color: AppColors.tertiary,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const PromotionsScreen())),
              ),
              _MenuCard(
                icon: Icons.history_rounded,
                label: l10n.accountRideHistory,
                caption: 'Past & upcoming trips',
                color: AppColors.success,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RideHistoryScreen())),
              ),
              _MenuCard(
                icon: Icons.notifications_rounded,
                label: l10n.accountNotifications,
                caption: unreadCount > 0 ? '$unreadCount unread' : 'All caught up',
                color: AppColors.warning,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NotificationsScreen())),
              ),
              _MenuCard(
                icon: Icons.shield_rounded,
                label: l10n.accountSafetyCenter,
                caption: 'SOS & trusted contacts',
                color: AppColors.danger,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SafetyCenterScreen())),
              ),
              _MenuCard(
                icon: Icons.support_agent_rounded,
                label: l10n.accountSupport,
                caption: 'FAQs & live chat',
                color: AppColors.textPrimary,
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SupportScreen())),
              ),
              _MenuCard(
                icon: Icons.book_rounded,
                label: l10n.accountAddressBook,
                caption: 'Home, work & favorites',
                color: const Color(0xFF00A8CC),
                onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AddressBookScreen())),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.verified_user_rounded, color: AppColors.primary),
            title: Text(l10n.accountSecurity, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AccountSecurityScreen())),
          ),
          const SizedBox(height: 10),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            leading: const Icon(Icons.settings_rounded, color: AppColors.primary),
            title: Text(l10n.accountSettings, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
        ],
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String caption;
  final Color color;
  final VoidCallback onTap;

  const _MenuCard({
    required this.icon,
    required this.label,
    required this.caption,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
              child: Icon(icon, color: color, size: 20),
            ),
            const Spacer(),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5)),
            const SizedBox(height: 2),
            Text(caption, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}
