import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

/// Real FCM/APNs push notifications (2.20 Notifications). All calls here
/// are genuine `firebase_messaging` usage — permission prompts, token
/// retrieval, and foreground/background message streams are real. What's
/// missing is a configured Firebase project (see setup notes below); every
/// method here checks `Firebase.apps.isEmpty` first and no-ops safely if
/// that setup hasn't been done yet, so the rest of the app never crashes
/// because push isn't configured.
///
/// ## Setup required before this actually delivers pushes
/// 1. Create a Firebase project, add Android/iOS apps to it.
/// 2. Run `flutterfire configure` (from the `firebase_cli` /
///    `flutterfire_cli` tools) to generate `lib/firebase_options.dart` and
///    drop `google-services.json` / `GoogleService-Info.plist` into place.
/// 3. Call `Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)`
///    in `main()` before `runApp` (see the try/catch there already).
/// 4. iOS additionally needs push notification capability enabled in Xcode
///    and an APNs auth key uploaded to the Firebase console.
class PushNotificationService {
  final FirebaseMessaging? _messaging = Firebase.apps.isEmpty ? null : FirebaseMessaging.instance;

  bool get isConfigured => _messaging != null;

  Future<bool> requestPermission() async {
    if (_messaging == null) return false;
    final settings = await _messaging.requestPermission(alert: true, badge: true, sound: true);
    return settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional;
  }

  /// The device's FCM registration token — send this to your backend so it
  /// knows where to deliver pushes for this user/device.
  Future<String?> getToken() async {
    if (_messaging == null) return null;
    try {
      return await _messaging.getToken();
    } catch (e) {
      debugPrint('Failed to get FCM token: $e');
      return null;
    }
  }

  /// Fires while the app is in the foreground. Pair with a local
  /// notification plugin if you want a system-tray banner while foregrounded
  /// (FCM alone only shows a banner automatically when backgrounded).
  Stream<RemoteMessage> get onMessage => FirebaseMessaging.onMessage;

  /// Fires when the user taps a notification and it opens/resumes the app —
  /// pair this with `go_router` (see `main.dart`) to deep-link straight to
  /// the relevant screen (e.g. a driver-arrival push opening the active
  /// ride, or a promo push opening `/promo/:code`).
  Stream<RemoteMessage> get onMessageOpenedApp => FirebaseMessaging.onMessageOpenedApp;

  /// Call once at startup to handle the case where the app was launched
  /// *from a terminated state* by tapping a notification (as opposed to
  /// resuming from background, which `onMessageOpenedApp` covers).
  Future<RemoteMessage?> getInitialMessage() async {
    if (_messaging == null) return null;
    return _messaging.getInitialMessage();
  }
}

/// Must be a top-level function (not a class method) — this is a real FCM
/// requirement for background message handling on Android.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Runs in a separate isolate; keep this minimal (e.g. just logging or
  // writing to local storage — no UI, no Riverpod ref available here).
  debugPrint('Handled a background message: ${message.messageId}');
}
