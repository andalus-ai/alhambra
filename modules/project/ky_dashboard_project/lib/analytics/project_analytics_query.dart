/// Explicit reporting window requested from the host analytics capability.
///
/// The end is exclusive. Both timestamps must be UTC so the host can apply
/// timezone-aware calendar boundaries before constructing this query.
final class ProjectAnalyticsQuery {
  ProjectAnalyticsQuery({
    required this.startUtc,
    required this.endExclusiveUtc,
    required this.timeZone,
    this.topPagesLimit = 10,
  }) {
    if (!startUtc.isUtc || !endExclusiveUtc.isUtc) {
      throw ArgumentError('Analytics query timestamps must be UTC.');
    }
    if (!endExclusiveUtc.isAfter(startUtc)) {
      throw ArgumentError('The exclusive end must be after the start.');
    }
    if (timeZone.trim().isEmpty) {
      throw ArgumentError.value(timeZone, 'timeZone', 'Must not be empty.');
    }
    if (topPagesLimit < 1 || topPagesLimit > 100) {
      throw ArgumentError.value(
        topPagesLimit,
        'topPagesLimit',
        'Must be between 1 and 100.',
      );
    }
  }

  final DateTime startUtc;
  final DateTime endExclusiveUtc;

  /// IANA timezone identifier used for calendar grouping, e.g. Asia/Jakarta.
  final String timeZone;
  final int topPagesLimit;
}
