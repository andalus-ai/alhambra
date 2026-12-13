import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/support_notification_settings_model.dart';

/// Single notification row, used in the Notifications screen.
class NotificationTile extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const NotificationTile({super.key, required this.notification, required this.onTap});

  IconData get _icon {
    switch (notification.category) {
      case NotificationCategory.booking:
        return Icons.event_available_rounded;
      case NotificationCategory.driverArrival:
        return Icons.directions_car_filled_rounded;
      case NotificationCategory.promotion:
        return Icons.local_offer_rounded;
      case NotificationCategory.wallet:
        return Icons.account_balance_wallet_rounded;
      case NotificationCategory.payment:
        return Icons.payment_rounded;
      case NotificationCategory.security:
        return Icons.security_rounded;
      case NotificationCategory.reminder:
        return Icons.alarm_rounded;
    }
  }

  Color get _color {
    switch (notification.category) {
      case NotificationCategory.promotion:
        return AppColors.tertiary;
      case NotificationCategory.security:
        return AppColors.danger;
      case NotificationCategory.wallet:
      case NotificationCategory.payment:
        return AppColors.success;
      default:
        return AppColors.primary;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: notification.isRead ? Colors.white : _color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(color: _color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(11)),
              child: Icon(_icon, size: 18, color: _color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notification.title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                  const SizedBox(height: 3),
                  Text(notification.body, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.3)),
                  const SizedBox(height: 5),
                  Text(_relativeTime(notification.receivedAt),
                      style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (!notification.isRead)
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 8,
                height: 8,
                decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }

  String _relativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}
