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
  /// Non-empty runtime arguments take precedence over compile-time defines.
  /// An explicit profile takes precedence over the legacy mode define.
  static AlhambraProfileContext resolve({
    String? profileId,
    String? legacyMode,
    Iterable<String> enabledCapabilities = const [],
  }) {
    return AlhambraProfileContext.resolve(
      registry: registry,
      explicitProfileId: _firstConfigured(profileId, _compiledProfileId),
      legacyMode: _firstConfigured(legacyMode, _compiledLegacyMode),
      enabledCapabilities: enabledCapabilities,
    );
  }

  static String? _firstConfigured(String? runtimeValue, String buildValue) {
    final runtime = runtimeValue?.trim();
    if (runtime != null && runtime.isNotEmpty) return runtime;

    final build = buildValue.trim();
    return build.isEmpty ? null : build;
  }
}
