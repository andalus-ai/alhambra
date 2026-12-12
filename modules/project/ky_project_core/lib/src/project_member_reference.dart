/// Reference to a principal supplied by Alhambra Identity or another host.
///
/// Project Core stores only the stable principal reference and project-local
/// participation metadata. It does not copy names, emails or credentials.
final class ProjectMemberReference {
  ProjectMemberReference({
    required this.principalId,
    this.role,
    this.allocationPercent,
  }) {
    if (principalId.trim().isEmpty) {
      throw ArgumentError.value(
        principalId,
        'principalId',
        'must not be empty',
      );
    }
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

  final String principalId;
  final String? role;

  /// Optional project allocation from 0 to 100 percent.
  final double? allocationPercent;
}
