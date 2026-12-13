/// A frequently asked question entry (2.19 Support).
class FaqItem {
  final String question;
  final String answer;
  const FaqItem({required this.question, required this.answer});
}

/// A support ticket / issue report category.
enum SupportIssueType { lostItem, refundRequest, fareDispute, driverComplaint, technicalIssue, other }

extension SupportIssueTypeX on SupportIssueType {
  String get label {
    switch (this) {
      case SupportIssueType.lostItem:
        return 'Lost item';
      case SupportIssueType.refundRequest:
        return 'Request refund';
      case SupportIssueType.fareDispute:
        return 'Dispute a fare';
      case SupportIssueType.driverComplaint:
        return 'Driver complaint';
      case SupportIssueType.technicalIssue:
        return 'Technical issue';
      case SupportIssueType.other:
        return 'Something else';
    }
  }
}

/// A single push/in-app notification (2.20 Notifications).
class AppNotification {
  final String id;
  final String title;
  final String body;
  final DateTime receivedAt;
  final NotificationCategory category;
  final bool isRead;

  const AppNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.receivedAt,
    required this.category,
    this.isRead = false,
  });

  AppNotification copyWith({bool? isRead}) => AppNotification(
        id: id,
        title: title,
        body: body,
        receivedAt: receivedAt,
        category: category,
        isRead: isRead ?? this.isRead,
      );
}

enum NotificationCategory { booking, driverArrival, promotion, wallet, payment, security, reminder }

extension NotificationCategoryX on NotificationCategory {
  String get label {
    switch (this) {
      case NotificationCategory.booking:
        return 'Booking';
      case NotificationCategory.driverArrival:
        return 'Driver arrival';
      case NotificationCategory.promotion:
        return 'Promotion';
      case NotificationCategory.wallet:
        return 'Wallet';
      case NotificationCategory.payment:
        return 'Payment';
      case NotificationCategory.security:
        return 'Security';
      case NotificationCategory.reminder:
        return 'Reminder';
    }
  }
}

/// App-wide settings (2.21 Settings). Kept flat/simple for a single provider.
class AppSettings {
  final bool notificationsEnabled;
  final bool promoNotificationsEnabled;
  final bool darkMode;
  final String language;
  final String defaultPaymentMethodId;
  final String preferredVehicleType;
  final bool dataSharingEnabled;

  const AppSettings({
    this.notificationsEnabled = true,
    this.promoNotificationsEnabled = true,
    this.darkMode = false,
    this.language = 'English',
    this.defaultPaymentMethodId = 'cash',
    this.preferredVehicleType = 'Economy',
    this.dataSharingEnabled = true,
  });

  AppSettings copyWith({
    bool? notificationsEnabled,
    bool? promoNotificationsEnabled,
    bool? darkMode,
    String? language,
    String? defaultPaymentMethodId,
    String? preferredVehicleType,
    bool? dataSharingEnabled,
  }) {
    return AppSettings(
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      promoNotificationsEnabled: promoNotificationsEnabled ?? this.promoNotificationsEnabled,
      darkMode: darkMode ?? this.darkMode,
      language: language ?? this.language,
      defaultPaymentMethodId: defaultPaymentMethodId ?? this.defaultPaymentMethodId,
      preferredVehicleType: preferredVehicleType ?? this.preferredVehicleType,
      dataSharingEnabled: dataSharingEnabled ?? this.dataSharingEnabled,
    );
  }
}
