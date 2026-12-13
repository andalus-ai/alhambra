import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/support_notification_settings_model.dart';

class NotificationsNotifier extends StateNotifier<List<AppNotification>> {
  NotificationsNotifier()
      : super([
          AppNotification(
            id: 'n1',
            title: 'Driver has arrived',
            body: 'Andi is waiting for you at the pickup point.',
            receivedAt: DateTime.now().subtract(const Duration(minutes: 5)),
            category: NotificationCategory.driverArrival,
          ),
          AppNotification(
            id: 'n2',
            title: '20% off your next ride',
            body: 'Use code RIDE20 before it expires.',
            receivedAt: DateTime.now().subtract(const Duration(hours: 3)),
            category: NotificationCategory.promotion,
          ),
          AppNotification(
            id: 'n3',
            title: 'Wallet top-up successful',
            body: 'Rp 200.000 has been added to your wallet.',
            receivedAt: DateTime.now().subtract(const Duration(days: 1)),
            category: NotificationCategory.wallet,
            isRead: true,
          ),
          AppNotification(
            id: 'n4',
            title: 'Payment received',
            body: 'Your card ending in 4821 was charged Rp 63.500.',
            receivedAt: DateTime.now().subtract(const Duration(days: 1, hours: 4)),
            category: NotificationCategory.payment,
            isRead: true,
          ),
          AppNotification(
            id: 'n5',
            title: 'New login detected',
            body: 'Your account was accessed from a new device.',
            receivedAt: DateTime.now().subtract(const Duration(days: 2)),
            category: NotificationCategory.security,
            isRead: true,
          ),
          AppNotification(
            id: 'n6',
            title: 'Upcoming scheduled ride',
            body: 'Your ride to Bandung Zoo is booked for Thursday.',
            receivedAt: DateTime.now().subtract(const Duration(days: 3)),
            category: NotificationCategory.reminder,
            isRead: true,
          ),
        ]);

  void markRead(String id) {
    state = [
      for (final n in state)
        if (n.id == id) n.copyWith(isRead: true) else n,
    ];
  }

  void markAllRead() {
    state = [for (final n in state) n.copyWith(isRead: true)];
  }
}

final notificationsProvider = StateNotifierProvider<NotificationsNotifier, List<AppNotification>>((ref) {
  return NotificationsNotifier();
});

final unreadNotificationsCountProvider = Provider<int>((ref) {
  return ref.watch(notificationsProvider).where((n) => !n.isRead).length;
});
