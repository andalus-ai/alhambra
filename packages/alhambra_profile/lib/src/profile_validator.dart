import 'profile_definition.dart';

class AlhambraProfileValidationIssue {
  const AlhambraProfileValidationIssue({
    required this.code,
    required this.capability,
    required this.message,
  });

  final String code;
  final String capability;
  final String message;

  @override
  String toString() => '$code: $message';
}

class AlhambraProfileValidationResult {
  AlhambraProfileValidationResult(
    Iterable<AlhambraProfileValidationIssue> issues,
  ) : issues = List.unmodifiable(issues);

  final List<AlhambraProfileValidationIssue> issues;

  bool get isValid => issues.isEmpty;
}

/// Validates profile requirements without creating adapters or side effects.
class AlhambraProfileValidator {
  const AlhambraProfileValidator();

  AlhambraProfileValidationResult validate({
    required AlhambraProfileDefinition profile,
    required Iterable<String> enabledCapabilities,
  }) {
    final enabled = enabledCapabilities.toSet();
    final issues = <AlhambraProfileValidationIssue>[];

    final missing = profile.requiredCapabilities.difference(enabled).toList()
      ..sort();
    for (final capability in missing) {
      issues.add(AlhambraProfileValidationIssue(
        code: 'profile.required_capability_missing',
        capability: capability,
        message: 'Profile "' + profile.id + '" requires "' + capability + '".',
      ));
    }

    final forbidden =
        profile.forbiddenCapabilities.intersection(enabled).toList()..sort();
    for (final capability in forbidden) {
      issues.add(AlhambraProfileValidationIssue(
        code: 'profile.forbidden_capability_enabled',
        capability: capability,
        message: 'Profile "' + profile.id + '" forbids "' + capability + '".',
      ));
    }

    return AlhambraProfileValidationResult(issues);
  }
}
