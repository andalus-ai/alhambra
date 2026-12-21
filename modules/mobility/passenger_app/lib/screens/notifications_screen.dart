import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../providers/notifications_provider.dart';
import '../widgets/common/empty_state.dart';
import '../widgets/notifications/notification_tile.dart';

/// 2.20 Notifications
/// Booking updates, driver arrival, promotions, wallet activity, payment
/// status, security alerts, ride reminders.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifications = ref.watch(notificationsProvider);
    final unread = ref.watch(unreadNotificationsCountProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (unread > 0)
            TextButton(
              onPressed: () => ref.read(notificationsProvider.notifier).markAllRead(),
              child: const Text('Mark all read'),
            ),
        ],
      ),
      body: notifications.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_off_rounded,
              title: 'No notifications yet',
              subtitle: 'Ride updates and offers will show up here',
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              itemCount: notifications.length,
              itemBuilder: (context, i) {
                final n = notifications[i];
                return NotificationTile(
                  notification: n,
                  onTap: () => ref.read(notificationsProvider.notifier).markRead(n.id),
                );
              },
            ),
    );
  }
}
