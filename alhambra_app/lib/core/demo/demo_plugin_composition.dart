import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import 'demo_data_store.dart';

/// Builds the domain plugin selection for one resolved deployment profile.
///
/// The demo factory is deliberately not evaluated for any non-demo profile,
/// so production readers and adapters remain explicitly host-injected.
typedef DemoDomainPluginFactory = Iterable<AlhambraPlugin> Function(
  DemoDataStore store,
);

List<AlhambraPlugin> selectDomainPluginsForProfile({
  required bool demoProfile,
  required Iterable<AlhambraPlugin> configuredPlugins,
  required DemoDataStore? demoStore,
  DemoDomainPluginFactory? demoPluginFactory,
}) {
  final selected = configuredPlugins.toList(growable: true);
  if (!demoProfile) return List.unmodifiable(selected);
  if (demoStore == null) {
    throw StateError('Demo plugin composition requires the demo data store.');
  }
  selected.addAll(demoPluginFactory?.call(demoStore) ?? const []);
  return List.unmodifiable(selected);
}
