/// Outcome of validating a proposed task date-range change.
enum KyGanttTaskDateRangeValidationKind { valid, warning, blocked }

class KyGanttTaskDateRangeValidation {
  const KyGanttTaskDateRangeValidation._(this.kind, [this.message]);

  const KyGanttTaskDateRangeValidation.valid()
      : this._(KyGanttTaskDateRangeValidationKind.valid);

  const KyGanttTaskDateRangeValidation.warning(String message)
      : this._(KyGanttTaskDateRangeValidationKind.warning, message);

  const KyGanttTaskDateRangeValidation.blocked(String message)
      : this._(KyGanttTaskDateRangeValidationKind.blocked, message);

  final KyGanttTaskDateRangeValidationKind kind;
  final String? message;

  bool get isValid => kind == KyGanttTaskDateRangeValidationKind.valid;
  bool get isWarning => kind == KyGanttTaskDateRangeValidationKind.warning;
  bool get isBlocking => kind == KyGanttTaskDateRangeValidationKind.blocked;
}
