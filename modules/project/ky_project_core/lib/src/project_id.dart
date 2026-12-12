/// Stable, opaque identifier for a project.
///
/// IDs are supplied by the owning application or persistence adapter. This
/// type deliberately does not generate IDs or impose a UUID format.
final class ProjectId {
  ProjectId(String value) : value = _validate(value);

  final String value;

  static String _validate(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, 'value', 'must not be empty');
    }
    return normalized;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is ProjectId && other.value == value;

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value;
}

/// A reference to a project owned by another bounded context or service.
final class ProjectReference {
  const ProjectReference({required this.id, this.displayName});

  final ProjectId id;
  final String? displayName;
}
