import 'extension_manifest.dart';
import 'plugin_dependency_resolver.dart';
import 'plugin_loader_platform_stub.dart'
    if (dart.library.io) 'plugin_loader_platform_io.dart' as platform;

/// A discovered plugin manifest and its opaque host-owned location.
///
/// The path is deliberately represented as a string so startup planning does
/// not expose `dart:io` types in the public runtime API. Hosts that need to
/// inspect or load files should use a platform-specific discovery adapter.
class DiscoveredPlugin {
  final ExtensionManifest manifest;
  final String directoryPath;

  const DiscoveredPlugin({
    required this.manifest,
    required this.directoryPath,
  });
}

/// Discovers plugin manifests through the current platform adapter.
///
/// Compiled-plugin startup does not require discovery: applications may build
/// [DiscoveredPlugin] values directly from trusted manifests. On platforms
/// without filesystem discovery, [scanPlugins] returns an empty result.
class PluginLoader {
  static List<String> get pluginDirectories => platform.pluginDirectories;

  static Future<List<DiscoveredPlugin>> scanPlugins() =>
      platform.scanPlugins();

  static Future<List<DiscoveredPlugin>> scanPluginsInDependencyOrder() async =>
      resolveDependencyOrder(await scanPlugins());

  static List<DiscoveredPlugin> resolveDependencyOrder(
    Iterable<DiscoveredPlugin> discovered, {
    PluginDependencyResolver resolver = const PluginDependencyResolver(),
  }) {
    final plugins = discovered.toList(growable: false);
    final byManifest = Map<ExtensionManifest, DiscoveredPlugin>.identity();

    for (final plugin in plugins) {
      byManifest[plugin.manifest] = plugin;
    }

    final plan = resolver.resolve(
      plugins.map((plugin) => plugin.manifest).toList(growable: false),
    );

    return List<DiscoveredPlugin>.unmodifiable(
      plan.map((manifest) => byManifest[manifest]!),
    );
  }
}
