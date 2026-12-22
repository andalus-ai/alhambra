import 'package:alhambra_profile/alhambra_profile.dart';

const _compiledProfileId = String.fromEnvironment('ALHAMBRA_PROFILE');
const _compiledLegacyMode = String.fromEnvironment('ALHAMBRA_MODE');

/// Adapts host build configuration to the framework-owned profile contract.
///
/// The application host owns configuration loading. Only non-secret profile
/// identifiers are accepted through Dart defines; credentials and secrets
/// must be supplied by trusted platform/server-side providers.
abstract final class AlhambraDeploymentProfileBootstrap {
  static final AlhambraProfileRegistry registry =
      AlhambraProfileRegistry.standard();

  /// Resolves the profile from explicit host inputs or compile-time defines.
  ///
  /// Runtime arguments are useful to embedding hosts and deterministic tests.
  /// An explicit profile takes precedence over the legacy mode define.
  static AlhambraProfileContext resolve({
    String? profileId,
    String? legacyMode,
    Iterable<String> enabledCapabilities = const [],
  }) {
    return AlhambraProfileContext.resolve(
      registry: registry,
      explicitProfileId: profileId ?? _compiledProfileId,
      legacyMode: legacyMode ?? _compiledLegacyMode,
      enabledCapabilities: enabledCapabilities,
    );
  }
}
