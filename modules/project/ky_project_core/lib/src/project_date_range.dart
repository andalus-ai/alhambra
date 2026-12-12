/// Inclusive project date range.
final class ProjectDateRange {
  ProjectDateRange({required this.start, required this.end}) {
    if (end.isBefore(start)) {
      throw ArgumentError.value(
        end,
        'end',
        'must be on or after the start date',
      );
    }
  }

  final DateTime start;
  final DateTime end;

  /// Number of calendar-day boundaries between the two values.
  ///
  /// This intentionally does not add one; callers can choose inclusive
  /// duration semantics for their planning convention.
  int get elapsedDays => end.difference(start).inDays;

  bool contains(DateTime date) =>
      !date.isBefore(start) && !date.isAfter(end);
}
