import 'discovered_plugin.dart';

/// Filesystem discovery is unavailable on this platform. Hosts should provide
/// trusted compiled manifests explicitly instead.
List<String> get pluginDirectories => const [];

Future<List<DiscoveredPlugin>> scanPlugins() async => const [];
