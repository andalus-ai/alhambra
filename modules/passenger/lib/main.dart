import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'localization/app_strings.dart';
import 'localization/locale_provider.dart';
import 'localization/passenger_localizations.dart';
import 'providers/accessibility_provider.dart';
import 'providers/observability_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/sync_queue_provider.dart';
import 'services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp();
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  } catch (e) {
    debugPrint('Firebase not configured yet — analytics/crashlytics/push are no-ops: $e');
  }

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
    if (!push.isConfigured) return;

    await push.requestPermission();
    push.onMessageOpenedApp.listen(_handleNotificationTap);
    final initialMessage = await push.getInitialMessage();
    if (initialMessage != null) _handleNotificationTap(initialMessage);
  }

  void _handleNotificationTap(RemoteMessage message) {
    final route = message.data['route'] as String?;
    if (route != null) ref.read(goRouterProvider).go(route);
  }

  @override
  Widget build(BuildContext context) {
    final darkMode = ref.watch(settingsProvider.select((s) => s.darkMode));
    final textScale = ref.watch(accessibilityProvider.select((a) => a.textScale));
    final router = ref.watch(goRouterProvider);
    final locale = ref.watch(localeProvider);

    // Restore the locale from the existing settings record, including legacy
    // display-name values written by older Passenger builds.
    ref.listen<String>(
      settingsProvider.select((settings) => settings.language),
      (_, storedValue) {
        ref.read(localeProvider.notifier).state =
            AppLocaleX.fromStoredValue(storedValue);
      },
    );

    ref.watch(syncCoordinatorProvider);

    return MaterialApp.router(
      title: 'Passenger App',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: darkMode ? ThemeMode.dark : ThemeMode.light,
      locale: locale.locale,
      localizationsDelegates: PassengerLocalizations.localizationsDelegates,
      supportedLocales: PassengerLocalizations.supportedLocales,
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
