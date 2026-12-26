/// A synthetic record contributed by one selected plugin for demo startup.
final class DemoDataFixture {
  DemoDataFixture({
    required this.id,
    required Map<String, Object> data,
  }) : data = Map.unmodifiable(data);

  /// Stable, plugin-local fixture identifier.
  final String id;

  /// Plugin-owned serialized record. Must explicitly declare synthetic=true.
  final Map<String, Object> data;
}

/// Opt-in contribution contract for plugin-owned demo fixtures.
///
/// Implementations must be deterministic and side-effect free. The host owns
/// persistence and reset; plugins own the shape and meaning of their records.
abstract interface class DemoDataContributor {
  /// Stable plugin namespace, normally identical to PluginMetadata.id.
  String get demoDataContributorId;

  /// Monotonically increasing schema version for this contributor's fixtures.
  int get demoDataSchemaVersion;

  /// Stable fixture set for the declared schema version.
  List<DemoDataFixture> get demoDataFixtures;
}
