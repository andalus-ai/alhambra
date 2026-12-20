import 'profile_definition.dart';
import 'profile_registry.dart';

enum AlhambraProfileResolutionSource {
  explicitProfile,
  legacyMode,
  defaultProfile,
}

class AlhambraProfileResolution {
  const AlhambraProfileResolution({
    required this.profile,
    required this.source,
  });

  final AlhambraProfileDefinition profile;
  final AlhambraProfileResolutionSource source;

  bool get usedLegacyMode =>
      source == AlhambraProfileResolutionSource.legacyMode;
}

/// Resolves profile identifiers without reading process or platform state.
///
/// Hosts inject values read from compile-time defines, environment variables,
/// configuration files, or deployment manifests.
class AlhambraProfileResolver {
  AlhambraProfileResolver({
    required this.registry,
    this.defaultProfileId = 'development',
  }) {
    registry.resolve(defaultProfileId);
  }

  final AlhambraProfileRegistry registry;
  final String defaultProfileId;

  /// Explicit profile wins, then legacy ALHAMBRA_MODE, then the default.
  /// Unknown values fail closed and never silently fall back.
  AlhambraProfileResolution resolve({
    String? explicitProfileId,
    String? legacyMode,
  }) {
    final explicit = _nonEmpty(explicitProfileId);
    if (explicit != null) {
      return AlhambraProfileResolution(
        profile: registry.resolve(explicit),
        source: AlhambraProfileResolutionSource.explicitProfile,
      );
    }

    final legacy = _nonEmpty(legacyMode);
    if (legacy != null) {
      final mapped = switch (legacy.toLowerCase()) {
        'development' => 'development',
        'production' => 'production',
        _ => throw FormatException(
            'Unsupported legacy ALHAMBRA_MODE value: "$legacy". '
            'Use ALHAMBRA_PROFILE instead.',
          ),
      };
      return AlhambraProfileResolution(
        profile: registry.resolve(mapped),
        source: AlhambraProfileResolutionSource.legacyMode,
      );
    }

    return AlhambraProfileResolution(
      profile: registry.resolve(defaultProfileId),
      source: AlhambraProfileResolutionSource.defaultProfile,
    );
  }

  String? _nonEmpty(String? value) {
    final normalized = value?.trim();
    return normalized == null || normalized.isEmpty ? null : normalized;
  }
}
