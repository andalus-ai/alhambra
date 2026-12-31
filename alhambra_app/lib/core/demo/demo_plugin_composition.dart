import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import 'demo_data_namespace_reader.dart';

/// Builds the domain plugin selection for one resolved deployment profile.
///
/// The demo factory is deliberately not evaluated for any non-demo profile,
/// so production readers and adapters remain explicitly host-injected.
typedef DemoDomainPluginFactory = Iterable<AlhambraPlugin> Function(
  DemoDataNamespaceReader fixtureReader,
);

List<AlhambraPlugin> selectDomainPluginsForProfile({
  required bool demoProfile,
  required Iterable<AlhambraPlugin> configuredPlugins,
  required DemoDataNamespaceReader? demoFixtureReader,
  DemoDomainPluginFactory? demoPluginFactory,
}) {
  final selected = configuredPlugins.toList(growable: true);
  if (!demoProfile) return List.unmodifiable(selected);
  if (demoFixtureReader == null) {
    throw StateError(
      'Demo plugin composition requires the demo fixture reader.',
    );
  }
  selected.addAll(demoPluginFactory?.call(demoFixtureReader) ?? const []);
  return List.unmodifiable(selected);
}
