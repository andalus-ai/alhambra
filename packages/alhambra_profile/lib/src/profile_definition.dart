enum AlhambraProfileKind {
  development,
  demo,
  staging,
  production,
  custom,
}

abstract final class AlhambraProfileCapabilities {
  static const persistentStorage = 'storage.persistent';
  static const secureStorage = 'storage.secure';
  static const authenticatedIdentity = 'identity.authenticated';
  static const durableAudit = 'audit.durable';
  static const productionIntegrations = 'integrations.production';
  static const mockIntegrations = 'integrations.mock';
  static const sampleData = 'data.sample';
  static const demoDataReset = 'data.demo_reset';
  static const debugTools = 'diagnostics.debug';
  static const productionCredentials = 'credentials.production';
}

/// Immutable policy requirements for one host deployment profile.
///
/// Required and forbidden capabilities describe effective capabilities
/// selected by the host. They do not create, configure, or authorize them.
class AlhambraProfileDefinition {
  AlhambraProfileDefinition({
    required String id,
    required this.kind,
    Iterable<String> requiredCapabilities = const [],
    Iterable<String> forbiddenCapabilities = const [],
  })  : id = _normalizeId(id),
        requiredCapabilities =
            Set.unmodifiable(_normalizeCapabilities(requiredCapabilities)),
        forbiddenCapabilities =
            Set.unmodifiable(_normalizeCapabilities(forbiddenCapabilities)) {
    final overlap = this.requiredCapabilities
        .intersection(this.forbiddenCapabilities);
    if (overlap.isNotEmpty) {
      throw ArgumentError(
        'Capabilities cannot be both required and forbidden: '
        '${overlap.toList()..sort()}',
      );
    }
  }

  final String id;
  final AlhambraProfileKind kind;
  final Set<String> requiredCapabilities;
  final Set<String> forbiddenCapabilities;

  bool get isProductionLike =>
      kind == AlhambraProfileKind.staging ||
      kind == AlhambraProfileKind.production;

  static List<AlhambraProfileDefinition> get standardProfiles =>
      List.unmodifiable([
        AlhambraProfileDefinition(
          id: 'development',
          kind: AlhambraProfileKind.development,
          forbiddenCapabilities: const {
            AlhambraProfileCapabilities.productionCredentials,
          },
        ),
        AlhambraProfileDefinition(
          id: 'demo',
          kind: AlhambraProfileKind.demo,
          requiredCapabilities: const {
            AlhambraProfileCapabilities.sampleData,
            AlhambraProfileCapabilities.demoDataReset,
          },
          forbiddenCapabilities: const {
            AlhambraProfileCapabilities.productionCredentials,
            AlhambraProfileCapabilities.productionIntegrations,
          },
        ),
        AlhambraProfileDefinition(
          id: 'staging',
          kind: AlhambraProfileKind.staging,
          requiredCapabilities: const {
            AlhambraProfileCapabilities.persistentStorage,
            AlhambraProfileCapabilities.secureStorage,
            AlhambraProfileCapabilities.authenticatedIdentity,
            AlhambraProfileCapabilities.durableAudit,
          },
          forbiddenCapabilities: const {
            AlhambraProfileCapabilities.sampleData,
            AlhambraProfileCapabilities.debugTools,
            AlhambraProfileCapabilities.productionCredentials,
          },
        ),
        AlhambraProfileDefinition(
          id: 'production',
          kind: AlhambraProfileKind.production,
          requiredCapabilities: const {
            AlhambraProfileCapabilities.persistentStorage,
            AlhambraProfileCapabilities.secureStorage,
            AlhambraProfileCapabilities.authenticatedIdentity,
            AlhambraProfileCapabilities.durableAudit,
            AlhambraProfileCapabilities.productionIntegrations,
          },
          forbiddenCapabilities: const {
            AlhambraProfileCapabilities.sampleData,
            AlhambraProfileCapabilities.debugTools,
            AlhambraProfileCapabilities.mockIntegrations,
            AlhambraProfileCapabilities.demoDataReset,
          },
        ),
      ]);

  static String _normalizeId(String value) {
    final normalized = value.trim().toLowerCase();
    if (!RegExp(r'^[a-z][a-z0-9]*(?:[._-][a-z0-9]+)*$')
        .hasMatch(normalized)) {
      throw ArgumentError.value(value, 'id', 'Invalid profile identifier');
    }
    return normalized;
  }

  static Set<String> _normalizeCapabilities(Iterable<String> values) {
    final result = <String>{};
    for (final value in values) {
      final normalized = value.trim().toLowerCase();
      if (!RegExp(r'^[a-z][a-z0-9]*(?:[._-][a-z0-9]+)*$')
          .hasMatch(normalized)) {
        throw ArgumentError.value(
          value,
          'capabilities',
          'Invalid capability identifier',
        );
      }
      result.add(normalized);
    }
    return result;
  }
}
