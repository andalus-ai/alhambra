import 'profile_definition.dart';
import 'profile_registry.dart';
import 'profile_resolver.dart';
import 'profile_validator.dart';

/// Immutable input for a host bootstrap sequence.
///
/// Construct this before opening production resources or starting plugins.
/// The context does not start, stop, or configure those resources.
class AlhambraProfileContext {
  AlhambraProfileContext._({
    required this.resolution,
    required Set<String> enabledCapabilities,
    required this.validation,
  }) : enabledCapabilities = Set.unmodifiable(enabledCapabilities);

  factory AlhambraProfileContext.resolve({
    required AlhambraProfileRegistry registry,
    required Iterable<String> enabledCapabilities,
    String? explicitProfileId,
    String? legacyMode,
    String defaultProfileId = 'development',
    AlhambraProfileValidator validator = const AlhambraProfileValidator(),
  }) {
    final resolution = AlhambraProfileResolver(
      registry: registry,
      defaultProfileId: defaultProfileId,
    ).resolve(
      explicitProfileId: explicitProfileId,
      legacyMode: legacyMode,
    );
    final capabilities = Set<String>.unmodifiable(enabledCapabilities);
    final validation = validator.validate(
      profile: resolution.profile,
      enabledCapabilities: capabilities,
    );
    return AlhambraProfileContext._(
      resolution: resolution,
      enabledCapabilities: capabilities,
      validation: validation,
    );
  }

  final AlhambraProfileResolution resolution;
  final Set<String> enabledCapabilities;
  final AlhambraProfileValidationResult validation;

  AlhambraProfileDefinition get profile => resolution.profile;
  bool get isReady => validation.isValid;

  void requireValid() {
    if (!isReady) {
      throw AlhambraProfileValidationException(validation);
    }
  }
}

class AlhambraProfileValidationException implements Exception {
  const AlhambraProfileValidationException(this.result);

  final AlhambraProfileValidationResult result;

  @override
  String toString() =>
      'AlhambraProfileValidationException: ' + result.issues.join('; ');
}
