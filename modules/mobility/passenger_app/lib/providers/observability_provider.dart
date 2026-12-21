import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/analytics_service.dart';
import '../services/crash_service.dart';
import '../services/push_notification_service.dart';

final analyticsServiceProvider = Provider<AnalyticsService>((ref) => AnalyticsService());
final crashServiceProvider = Provider<CrashService>((ref) => CrashService());
final pushNotificationServiceProvider = Provider<PushNotificationService>((ref) => PushNotificationService());
