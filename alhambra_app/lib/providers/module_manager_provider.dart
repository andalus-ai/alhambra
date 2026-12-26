import 'dart:developer' as developer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:alhambra_extension/alhambra_extension.dart';
import '../core/license/license_service.dart';
import '../core/license/pro_plugin_host.dart';
import '../core/plugins/builtin_plugin_loader.dart';
import '../core/plugins/alhambra_community_plugin_bundle.dart';

final extensionRuntimeProvider = Provider<ExtensionRuntime>((ref) {
  return ExtensionRuntime();
});
final moduleManagerProvider = Provider<ModuleManager>((ref) {
  final runtime = ref.watch(extensionRuntimeProvider);
  return ModuleManager(runtime: runtime);
});

/// Platform plugin instances selected by the current host composition.
final platformPluginBundleProvider = Provider<List<AlhambraPlugin>>((ref) {
  return AlhambraCommunityPluginBundle.createPlatformPlugins();
});

final pluginManagerProvider = Provider<PluginManager>((ref) {
  final runtime = ref.watch(extensionRuntimeProvider);
  final manager = PluginManager(runtime: runtime);
  BuiltInPluginLoader(
    pluginManager: manager,
    platformPlugins: ref.watch(platformPluginBundleProvider),
    domainPluginPacks: ref.watch(injectedDomainPluginPacksProvider),
    onPluginError: (plugin, error, stackTrace) {
      developer.log(
        'Failed to activate plugin ${plugin.metadata.id}',
        name: 'alhambra.plugins',
        error: error,
        stackTrace: stackTrace,
      );
    },
  ).loadAll();
  return manager;
});

final injectedDomainPluginPacksProvider = Provider<List<AlhambraPlugin>>((ref) {
  return const [];
});
final injectedProPluginsProvider = Provider<List<AlhambraPlugin>>((ref) {
  return const [];
});

final proPluginHostProvider = Provider<ProPluginHost>((ref) {
  final pluginManager = ref.watch(pluginManagerProvider);
  final licenseInfo = ref.watch(licenseProvider);
  final proPlugins = ref.watch(injectedProPluginsProvider);
  final host = ProPluginHost(
    pluginManager: pluginManager,
    proPlugins: proPlugins,
  );
  host.syncPlugins(licenseInfo.edition);
  return host;
});
