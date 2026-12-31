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
import 'core/plugins/alhambra_community_plugin_bundle.dart';
import 'providers/module_manager_provider.dart';
import 'providers/locale_preference_provider.dart';
import 'providers/deployment_profile_provider.dart';
import 'providers/demo_data_service_provider.dart';
import 'core/deployment/alhambra_deployment_profile.dart';
import 'core/demo/demo_data_service.dart';
import 'core/demo/demo_data_namespace_reader.dart';
import 'core/demo/demo_plugin_composition.dart';
import 'core/demo/hive_demo_data_store.dart';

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

Future<Box<dynamic>?> _initHiveStorage(
  AlhambraEdition edition, {
  required String profileId,
}) async {
  Directory storageDir;
  try {
    final appSupport = await getApplicationSupportDirectory();
    final profileStoragePath = profileId == 'demo'
        ? '${appSupport.path}/alhambra/demo/${edition.name}'
        : '${appSupport.path}/alhambra/${edition.name}';
    storageDir = Directory(profileStoragePath);
  } catch (_) {
    final home = Platform.environment['HOME'] ?? '.';
    final profileStoragePath = profileId == 'demo'
        ? '$home/.alhambra/storage/demo/${edition.name}'
        : '$home/.alhambra/storage/${edition.name}';
    storageDir = Directory(profileStoragePath);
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

  if (profileId == 'demo') {
    return Hive.openBox<dynamic>('alhambra_demo_data');
  }
  return null;
}

Future<void> runAlhambraApp({
  AlhambraEdition edition = AlhambraEdition.community,
  List<AlhambraPlugin> additionalPlugins = const [],
  List<AlhambraPlugin> additionalDomainPlugins = const [],
  DemoDomainPluginFactory? demoDomainPluginFactory,
  String? profileId,
  String? legacyMode,
  Iterable<String> enabledProfileCapabilities = const [],
}) async {
  final preliminaryContext = AlhambraDeploymentProfileBootstrap.resolve(
    profileId: profileId,
    legacyMode: legacyMode,
    enabledCapabilities: enabledProfileCapabilities,
  );

  // Unknown profiles, non-demo profiles and explicitly forbidden demo
  // capabilities fail before storage or plugin initialization.
  final hasForbiddenCapability = preliminaryContext.validation.issues.any(
    (issue) => issue.code == 'profile.forbidden_capability_enabled',
  );
  if (preliminaryContext.profile.kind != AlhambraProfileKind.demo ||
      hasForbiddenCapability) {
    preliminaryContext.requireValid();
  }

  WidgetsFlutterBinding.ensureInitialized();
  coreChartsBundle.register();

  // Resolve the platform bundle once. Domain plugins are selected after the
  // demo store exists so demo-only adapters can be composed safely.
  final platformPlugins =
      AlhambraCommunityPluginBundle.createPlatformPlugins();

  final demoBox = await _initHiveStorage(
    edition,
    profileId: preliminaryContext.profile.id,
  );
  final demoStore = demoBox == null ? null : HiveDemoDataStore(demoBox);
  final demoFixtureReader =
      demoStore == null ? null : DemoDataNamespaceReader(demoStore);
  final selectedDomainPlugins = selectDomainPluginsForProfile(
    demoProfile: preliminaryContext.profile.kind == AlhambraProfileKind.demo,
    configuredPlugins: additionalDomainPlugins,
    demoFixtureReader: demoFixtureReader,
    demoPluginFactory: demoDomainPluginFactory,
  );
  final selectedPlugins = [...platformPlugins, ...selectedDomainPlugins];
  final enabledCapabilities = Set<String>.from(enabledProfileCapabilities);
  DemoDataService? demoDataService;

  if (preliminaryContext.profile.kind == AlhambraProfileKind.demo) {
    if (demoStore == null) {
      throw StateError('Demo profile storage was not initialized.');
    }
    demoDataService = DemoDataService(
      demoStore,
      contributors: _demoDataContributorsFor(selectedPlugins),
    );
    await demoDataService.seedIfEmpty();
    enabledCapabilities
      ..add(AlhambraProfileCapabilities.sampleData)
      ..add(AlhambraProfileCapabilities.demoDataReset);
  }

  final profileContext = AlhambraDeploymentProfileBootstrap.resolve(
    profileId: preliminaryContext.profile.id,
    enabledCapabilities: enabledCapabilities,
  );
  profileContext.requireValid();
  HttpOverrides.global = _NoProxyOverrides();

  final container = ProviderContainer(
    overrides: [
      deploymentProfileContextProvider.overrideWithValue(profileContext),
      platformPluginBundleProvider.overrideWithValue(platformPlugins),
      injectedDomainPluginPacksProvider.overrideWithValue(
        selectedDomainPlugins,
      ),
      if (demoDataService != null)
        demoDataServiceProvider.overrideWithValue(demoDataService),
      injectedProPluginsProvider.overrideWithValue(additionalPlugins),
    ],
  );

  final licenseNotifier = container.read(licenseProvider.notifier);
  licenseNotifier.switchEdition(edition);
  container.read(pluginManagerProvider);
  container.read(proPluginHostProvider);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const AlhambraApp(),
    ),
  );
}

List<DemoDataContributor> _demoDataContributorsFor(
  Iterable<AlhambraPlugin> plugins,
) {
  final contributors = <DemoDataContributor>[];
  for (final plugin in plugins) {
    if (plugin is! DemoDataContributor) continue;
    if (plugin.demoDataContributorId != plugin.metadata.id) {
      throw StateError(
        'Demo data contributor ID must match plugin ID: '
        '${plugin.metadata.id}.',
      );
    }
    contributors.add(plugin);
  }
  return List.unmodifiable(contributors);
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
