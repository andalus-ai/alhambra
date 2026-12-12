/// Reference to a principal supplied by Alhambra Identity or another host.
///
/// Project Core stores only the stable principal reference and project-local
/// participation metadata. It does not copy names, emails or credentials.
final class ProjectMemberReference {
  ProjectMemberReference({
    required String principalId,
    this.role,
    this.allocationPercent,
  }) : principalId = _normalizePrincipalId(principalId) {
    final allocation = allocationPercent;
    if (allocation != null &&
        (!allocation.isFinite || allocation < 0 || allocation > 100)) {
      throw ArgumentError.value(
        allocation,
        'allocationPercent',
        'must be between 0 and 100',
      );
    }
  }

  /// Stable, whitespace-normalized principal identifier from the host.
  final String principalId;
  final String? role;

  /// Optional project allocation from 0 to 100 percent.
  final double? allocationPercent;

  static String _normalizePrincipalId(String value) {
    final normalized = value.trim();
    if (normalized.isEmpty) {
      throw ArgumentError.value(
        value,
        'principalId',
        'must not be empty',
      );
    }
    return normalized;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProjectMemberReference &&
          other.principalId == principalId &&
          other.role == role &&
          other.allocationPercent == allocationPercent;

  @override
  int get hashCode => Object.hash(principalId, role, allocationPercent);
}
