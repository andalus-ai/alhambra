import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'providers/accessibility_provider.dart';
import 'providers/observability_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/sync_queue_provider.dart';
import 'services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Real Firebase initialization — wrapped in try/catch because this
  // sandbox/most fresh clones won't have a configured Firebase project yet
  // (see the setup notes in push_notification_service.dart). Analytics,
  // Crashlytics, and push notifications all check `Firebase.apps.isEmpty`
  // internally and no-op safely if this didn't succeed, so the app never
  // crashes because observability isn't configured.
  try {
    await Firebase.initializeApp();
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    // Must be a top-level function (see push_notification_service.dart) —
    // handles pushes that arrive while the app is fully backgrounded/killed.
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase not configured yet — analytics/crashlytics/push are no-ops: $e');
  }

  // Real Stripe publishable key goes here once you have one (test keys are
  // safe to ship in-app; secret keys never are — see
  // repositories/payment_gateway_repository.dart for what the secret key is
  // actually used for, server-side).
  Stripe.publishableKey = const String.fromEnvironment('STRIPE_PUBLISHABLE_KEY', defaultValue: '');

  runApp(const ProviderScope(child: PassengerApp()));
}

class PassengerApp extends ConsumerStatefulWidget {
  const PassengerApp({super.key});

  @override
  ConsumerState<PassengerApp> createState() => _PassengerAppState();
}

class _PassengerAppState extends ConsumerState<PassengerApp> {
  @override
  void initState() {
    super.initState();
    _initPushNotifications();
  }

  Future<void> _initPushNotifications() async {
    final push = ref.read(pushNotificationServiceProvider);
    if (!push.isConfigured) return; // Firebase isn't set up — nothing to do.

    await push.requestPermission();

    // Deep-link a tapped notification straight to the relevant screen,
    // reusing the same routes `passengerapp://...` links use.
    push.onMessageOpenedApp.listen(_handleNotificationTap);
    final initialMessage = await push.getInitialMessage();
    if (initialMessage != null) _handleNotificationTap(initialMessage);
  }

  void _handleNotificationTap(RemoteMessage message) {
    final route = message.data['route'] as String?;
    if (route != null) {
      ref.read(goRouterProvider).go(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = ref.watch(settingsProvider.select((s) => s.darkMode));
    final textScale = ref.watch(accessibilityProvider.select((a) => a.textScale));
    final router = ref.watch(goRouterProvider);

    // Keeps the offline-sync coordinator alive for the whole app session so
    // it can react to isOnlineProvider flipping true->false regardless of
    // which screen is currently on top (2.22 Offline & Connectivity).
    ref.watch(syncCoordinatorProvider);

    return MaterialApp.router(
      title: 'Passenger App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      // 2.1/2.21 Accessibility: apply the passenger's chosen text scale
      // globally rather than relying on each screen to opt in.
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        );
      },
      routerConfig: router,
    );
  }
}
