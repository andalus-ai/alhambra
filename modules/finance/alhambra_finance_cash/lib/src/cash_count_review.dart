import 'cash_count.dart';
import 'cash_scope.dart';

/// Terminal disposition of a non-zero physical count variance.
enum CashCountReviewStatus { pending, approvedForAdjustment, rejected }

/// Latest immutable review state for a recorded count.
final class CashCountReviewSnapshot {
  const CashCountReviewSnapshot({
    required this.count,
    required this.status,
    required this.revision,
    this.lastReviewedBy,
    this.lastReviewedAt,
    this.dispositionReason,
  });

  final CashCount count;
  final CashCountReviewStatus status;
  final int revision;
  final String? lastReviewedBy;
  final DateTime? lastReviewedAt;
  final String? dispositionReason;
}

/// Append-only reviewer decision. Approval authorizes a separate adjustment
/// command; it never mutates a cash balance itself.
final class CashCountReviewDecision {
  CashCountReviewDecision({
    required this.scope,
    required this.countId,
    required this.expectedReviewRevision,
    required this.status,
    required this.actorId,
    required this.reason,
    required DateTime occurredAt,
  }) : occurredAt = occurredAt.toUtc() {
    if (countId.trim().isEmpty || actorId.trim().isEmpty || reason.trim().isEmpty) {
      throw ArgumentError('Count review identity and reason must not be blank.');
    }
    if (expectedReviewRevision < 1) {
      throw ArgumentError.value(expectedReviewRevision, 'expectedReviewRevision');
    }
    if (status == CashCountReviewStatus.pending) {
      throw ArgumentError('A reviewer decision must be approved or rejected.');
    }
  }

  final CashScope scope;
  final String countId;
  final int expectedReviewRevision;
  final CashCountReviewStatus status;
  final String actorId;
  final String reason;
  final DateTime occurredAt;
}
