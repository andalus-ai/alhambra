/// Inclusive calendar-date range for a project.
///
/// Time-of-day and UTC offset components are ignored. Project planning dates
/// are calendar dates, not elapsed-time instants.
final class ProjectDateRange {
  ProjectDateRange({required this.start, required this.end}) {
    if (_calendarDate(end).isBefore(_calendarDate(start))) {
      throw ArgumentError.value(
        end,
        'end',
        'must be on or after the start date',
      );
    }
  }

  final DateTime start;
  final DateTime end;

  /// Number of calendar-day boundaries between the two dates.
  int get elapsedDays =>
      _calendarDate(end).difference(_calendarDate(start)).inDays;

  /// Whether [date] falls on or between the inclusive calendar dates.
  bool contains(DateTime date) {
    final candidate = _calendarDate(date);
    return !candidate.isBefore(_calendarDate(start)) &&
        !candidate.isAfter(_calendarDate(end));
  }

  static DateTime _calendarDate(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day);
}
