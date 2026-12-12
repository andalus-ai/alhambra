/// Immutable presentation definition for one host-provided Tenun chart.
final class TenunChartDefinition {
  factory TenunChartDefinition({
    required String id,
    required String title,
    String? description,
    required Map<String, dynamic> jsonConfig,
  }) {
    final normalizedId = id.trim();
    if (normalizedId.isEmpty || normalizedId != id) {
      throw ArgumentError.value(id, 'id', 'Must be non-empty and trimmed.');
    }
    final normalizedTitle = title.trim();
    if (normalizedTitle.isEmpty) {
      throw ArgumentError.value(title, 'title', 'Must not be empty.');
    }
    final chartType = jsonConfig['type'];
    if (chartType is! String || chartType.trim().isEmpty) {
      throw ArgumentError.value(
        jsonConfig,
        'jsonConfig',
        'Must contain a non-empty string "type".',
      );
    }

    return TenunChartDefinition._(
      id: normalizedId,
      title: normalizedTitle,
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim(),
      jsonConfig: _freezeJsonMap(jsonConfig),
    );
  }

  const TenunChartDefinition._({
    required this.id,
    required this.title,
    required this.description,
    required this.jsonConfig,
  });

  final String id;
  final String title;
  final String? description;

  /// A recursively unmodifiable JSON payload passed to Tenun without
  /// introducing a second chart configuration model.
  final Map<String, dynamic> jsonConfig;
}

Map<String, dynamic> _freezeJsonMap(Map<String, dynamic> source) {
  return Map<String, dynamic>.unmodifiable({
    for (final entry in source.entries)
      entry.key: _freezeJsonValue(entry.value, entry.key),
  });
}

dynamic _freezeJsonValue(dynamic value, String path) {
  if (value == null || value is String || value is bool || value is int) {
    return value;
  }
  if (value is double) {
    if (!value.isFinite) {
      throw ArgumentError.value(value, path, 'Must be a finite JSON number.');
    }
    return value;
  }
  if (value is List) {
    return List<dynamic>.unmodifiable([
      for (var index = 0; index < value.length; index++)
        _freezeJsonValue(value[index], '$path[$index]'),
    ]);
  }
  if (value is Map) {
    final copy = <String, dynamic>{};
    for (final entry in value.entries) {
      if (entry.key is! String) {
        throw ArgumentError.value(
          entry.key,
          path,
          'JSON object keys must be strings.',
        );
      }
      final key = entry.key as String;
      copy[key] = _freezeJsonValue(entry.value, '$path.$key');
    }
    return Map<String, dynamic>.unmodifiable(copy);
  }
  throw ArgumentError.value(
    value,
    path,
    'Must contain only JSON-compatible values.',
  );
}
