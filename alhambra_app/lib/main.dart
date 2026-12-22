import 'dart:io';
import 'package:flutter/material.dart';
import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tenun/registry/bundle_core.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'config/translations/app_localizations.dart';
import 'screens/main_home_screen.dart';
import 'screens/locale_settings_page.dart';
import 'theme/app_colors.dart';
import 'core/license/edition.dart';
import 'core/license/license_service.dart';
import 'providers/module_manager_provider.dart';
import 'providers/locale_preference_provider.dart';
import 'providers/deployment_profile_provider.dart';
import 'core/deployment/alhambra_deployment_profile.dart';

class _NoProxyOverrides extends HttpOverrides {
  @override
  String findProxyFromEnvironment(Uri url, Map<String, String>? environment) {
    if (url.host == '127.0.0.1' ||
        url.host == 'localhost' ||
        url.host == '::1') {
      return 'DIRECT';
    }
    return super.findProxyFromEnvironment(url, environment);
  }
}

Future<void> _initHiveStorage(AlhambraEdition edition) async {
  Directory storageDir;
  try {
    final appSupport = await getApplicationSupportDirectory();
    storageDir = Directory('${appSupport.path}/alhambra/${edition.name}');
  } catch (_) {
    final home = Platform.environment['HOME'] ?? '.';
    storageDir = Directory('$home/.alhambra/storage/${edition.name}');
  }

  if (!storageDir.existsSync()) {
    storageDir.createSync(recursive: true);
  }

  try {
    for (final entity in storageDir.listSync()) {
      if (entity is File && entity.path.endsWith('.lock')) {
        try {
          entity.deleteSync();
        } catch (_) {}
      }
    }
  } catch (_) {}

  await Hive.initFlutter(storageDir.path);

  for (final boxName in [
    'alhambra_prefs',
    'alhambra_sessions',
    'alhambra_chat_history',
  ]) {
    try {
      await Hive.openBox(boxName);
    } catch (_) {
      File('${storageDir.path}/$boxName.lock').deleteSync();
      await Hive.openBox(boxName);
    }
  }
}

Future<void> runAlhambraApp({
  AlhambraEdition edition = AlhambraEdition.community,
  List<AlhambraPlugin> additionalPlugins = const [],
  String? profileId,
  String? legacyMode,
  Iterable<String> enabledProfileCapabilities = const [],
}) async {
  final profileContext = AlhambraDeploymentProfileBootstrap.resolve(
    profileId: profileId,
    legacyMode: legacyMode,
    enabledCapabilities: enabledProfileCapabilities,
  );
  profileContext.requireValid();

  WidgetsFlutterBinding.ensureInitialized();
  coreChartsBundle.register();

  await _initHiveStorage(edition);
  HttpOverrides.global = _NoProxyOverrides();

  final container = ProviderContainer(
    overrides: [
      deploymentProfileContextProvider.overrideWithValue(profileContext),
      injectedProPluginsProvider.overrideWithValue(additionalPlugins),
    ],
  );

  final licenseNotifier = container.read(licenseProvider.notifier);
  licenseNotifier.switchEdition(edition);
  container.read(pluginManagerProvider);
  container.read(proPluginHostProvider);

  runApp(UncontrolledProviderScope(
    container: container,
    child: const AlhambraApp(),
  ));
}

void main() async {
  await runAlhambraApp(edition: AlhambraEdition.community);
}

final _localizationConfig = AlhambraLocalizationConfig(
  supportedLocales: AppLocalizations.supportedLocales,
  fallbackLocale: const Locale('en'),
  delegates: AppLocalizations.localizationsDelegates,
);

class AlhambraApp extends ConsumerWidget {
  const AlhambraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final localePreference = ref.watch(localePreferenceProvider);
    return MaterialApp(
      onGenerateTitle: (context) =>
          AppLocalizations.of(context)?.appName ?? 'Alhambra',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      locale: localePreference.locale,
      localizationsDelegates: _localizationConfig.delegates,
      supportedLocales: _localizationConfig.supportedLocales,
      localeListResolutionCallback: (preferredLocales, _) =>
          _localizationConfig.resolve(preferredLocales),
      routes: {
        '/settings/language': (_) => const LocaleSettingsPage(),
      },
      home: const MainHomeScreen(),
    );
  }
}
