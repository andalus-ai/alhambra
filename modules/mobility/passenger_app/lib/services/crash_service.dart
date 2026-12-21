import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Real Firebase Crashlytics — genuine `recordError`/`log` calls. No-ops
/// (falls back to `debugPrint`) if Firebase hasn't been configured, so this
/// is always safe to call. See `push_notification_service.dart` for the
/// one-time Firebase project setup this and [AnalyticsService] both need.
class CrashService {
  bool get _configured => Firebase.apps.isNotEmpty;

  Future<void> recordError(Object error, StackTrace? stack, {bool fatal = false, String? reason}) async {
    if (!_configured) {
      debugPrint('[CrashService] $error${reason != null ? ' ($reason)' : ''}');
      return;
    }
    await FirebaseCrashlytics.instance.recordError(error, stack, fatal: fatal, reason: reason);
  }

  Future<void> log(String message) async {
    if (!_configured) {
      debugPrint('[CrashService] $message');
      return;
    }
    await FirebaseCrashlytics.instance.log(message);
  }

  Future<void> setUserId(String id) async {
    if (!_configured) return;
    await FirebaseCrashlytics.instance.setUserIdentifier(id);
  }

  Future<void> setCustomKey(String key, Object value) async {
    if (!_configured) return;
    await FirebaseCrashlytics.instance.setCustomKey(key, value);
  }
}
