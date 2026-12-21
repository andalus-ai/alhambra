import 'profile_definition.dart';

class AlhambraProfileRegistry {
  AlhambraProfileRegistry(Iterable<AlhambraProfileDefinition> definitions) {
    final indexed = <String, AlhambraProfileDefinition>{};
    for (final definition in definitions) {
      if (indexed.containsKey(definition.id)) {
        throw ArgumentError.value(
          definition.id,
          'definitions',
          'Duplicate Alhambra profile identifier',
        );
      }
      indexed[definition.id] = definition;
    }
    if (indexed.isEmpty) {
      throw ArgumentError('At least one Alhambra profile must be registered');
    }
    _definitions = Map.unmodifiable(indexed);
  }

  factory AlhambraProfileRegistry.standard({
    Iterable<AlhambraProfileDefinition> additionalProfiles = const [],
  }) {
    return AlhambraProfileRegistry([
      ...AlhambraProfileDefinition.standardProfiles,
      ...additionalProfiles,
    ]);
  }

  late final Map<String, AlhambraProfileDefinition> _definitions;

  List<AlhambraProfileDefinition> get profiles =>
      List.unmodifiable(_definitions.values);

  bool contains(String id) => _definitions.containsKey(id.trim().toLowerCase());

  AlhambraProfileDefinition resolve(String id) {
    final normalized = id.trim().toLowerCase();
    final definition = _definitions[normalized];
    if (definition == null) {
      throw UnknownAlhambraProfileException(normalized);
    }
    return definition;
  }
}

class UnknownAlhambraProfileException implements Exception {
  const UnknownAlhambraProfileException(this.profileId);

  final String profileId;

  @override
  String toString() =>
      'UnknownAlhambraProfileException: profile "$profileId" is not registered.';
}
