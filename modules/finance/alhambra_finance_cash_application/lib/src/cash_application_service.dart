import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';
import 'package:ky_money/ky_money.dart';

import 'cash_execution_context.dart';

/// Coordinates trusted context, authorization and the Cash transaction port.
///
/// This package deliberately has no dependency on SQLite, POS, Payment or
/// Accounting. The host supplies identity, policy, clock and persistence.
final class CashApplicationService {
  const CashApplicationService({
    required CashUnitOfWork unitOfWork,
    required CashExecutionContextProvider contextProvider,
    required CashAccessPolicy accessPolicy,
    required CashClock clock,
    CashVarianceApprovalPolicy? varianceApprovalPolicy,
  }) : _varianceApprovalPolicy = varianceApprovalPolicy,
       _unitOfWork = unitOfWork,
       _contextProvider = contextProvider,
       _accessPolicy = accessPolicy,
       _clock = clock;

  final CashUnitOfWork _unitOfWork;
  final CashExecutionContextProvider _contextProvider;
  final CashAccessPolicy _accessPolicy;
  final CashClock _clock;
  final CashVarianceApprovalPolicy? _varianceApprovalPolicy;

  Future<void> createAccount({
    required CashAccount account,
    required String reason,
  }) async {
    final context = await _contextProvider.resolve();
    _requireScope(context, account.scope);
    await _accessPolicy.authorize(
      context: context,
      permission: CashPermission.accountCreate,
    );
    await _unitOfWork.runInTransaction(
      (transaction) => transaction.createAccount(
        account: account,
        actorId: context.actorId,
        reason: _required(reason, 'reason'),
        occurredAt: _clock.now(),
      ),
    );
  }

  Future<CashAppendReceipt> appendMovement(
    CashMovement movement,
  ) async {
    final context = await _contextProvider.resolve();
    _requireScope(context, movement.scope);
    if (movement.actorId != context.actorId) {
      throw const CashApplicationException(
        'Movement actor must match the authenticated actor.',
      );
    }
    for (final accountId in movement.affectedAccountIds) {
      await _accessPolicy.authorize(
        context: context,
        permission: CashPermission.movementAppend,
        resourceId: accountId,
      );
    }
    return _unitOfWork.runInTransaction((transaction) async {
      final revisions = <String, int>{};
      for (final accountId in movement.affectedAccountIds) {
        final account = await transaction.getAccount(context.scope, accountId);
        final balance = await transaction.getBalance(context.scope, accountId);
        if (account == null || balance == null) {
          throw CashApplicationException('Cash account not found: $accountId');
        }
        if (!account.canAcceptMovements) {
          throw CashApplicationException('Cash account is not active: $accountId');
        }
        if (account.currency != movement.amount.currency ||
            balance.balance.currency != movement.amount.currency) {
          throw const CashApplicationException(
            'Movement and account currencies must match.',
          );
        }
        revisions[accountId] = balance.accountRevision;
      }
      return transaction.appendMovement(
        movement,
        expectedAccountRevisions: revisions,
      );
    });
  }

  Future<CashCount> recordCount({
    required String countId,
    required String accountId,
    required Money countedBalance,
    required String reason,
  }) async {
    final context = await _contextProvider.resolve();
    await _accessPolicy.authorize(
      context: context,
      permission: CashPermission.countRecord,
      resourceId: accountId,
    );
    return _unitOfWork.runInTransaction((transaction) async {
      final account = await transaction.getAccount(context.scope, accountId);
      final snapshot = await transaction.getBalance(context.scope, accountId);
      if (account == null || snapshot == null) {
        throw CashApplicationException('Cash account not found: $accountId');
      }
      if (account.kind != CashAccountKind.physicalDrawer &&
          account.kind != CashAccountKind.pettyCashFund) {
        throw const CashApplicationException(
          'Physical counts are only supported for physical cash accounts.',
        );
      }
      if (!account.canAcceptMovements) {
        throw const CashApplicationException(
          'A suspended or closed account cannot be counted.',
        );
      }
      if (countedBalance.currency != account.currency ||
          snapshot.balance.currency != account.currency) {
        throw const CashApplicationException(
          'Count and account currencies must match.',
        );
      }
      final count = CashCount(
        countId: _required(countId, 'countId'),
        scope: context.scope,
        accountId: accountId,
        expectedBalance: snapshot.balance,
        countedBalance: countedBalance,
        accountRevision: snapshot.accountRevision,
        countedBy: context.actorId,
        countedAt: _clock.now(),
        reason: _required(reason, 'reason'),
      );
      await transaction.appendCount(count);
      return count;
    });
  }

  Future<CashAccount> changeAccountStatus({
    required String accountId,
    required CashAccountStatus nextStatus,
    required int expectedRevision,
    required String reason,
    DateTime? closedAt,
  }) async {
    final context = await _contextProvider.resolve();
    await _accessPolicy.authorize(
      context: context,
      permission: CashPermission.accountManage,
      resourceId: accountId,
    );
    return _unitOfWork.runInTransaction(
      (transaction) => transaction.changeAccountStatus(
        scope: context.scope,
        accountId: accountId,
        nextStatus: nextStatus,
        expectedRevision: expectedRevision,
        actorId: context.actorId,
        reason: _required(reason, 'reason'),
        occurredAt: _clock.now(),
        closedAt: closedAt,
      ),
    );
  }


  /// Records an independent terminal disposition for a non-zero count variance.
  /// Approval is only permission to initiate a separate adjustment command.
  Future<void> reviewCountVariance({
    required String countId,
    required CashCountReviewStatus disposition,
    required String reason,
  }) async {
    if (disposition == CashCountReviewStatus.pending) {
      throw const CashApplicationException('A review disposition must be approved or rejected.');
    }
    final context = await _contextProvider.resolve();
    final permission = disposition == CashCountReviewStatus.approvedForAdjustment
        ? CashPermission.countReviewApprove
        : CashPermission.countReviewReject;
    await _accessPolicy.authorize(
      context: context,
      permission: permission,
      resourceId: countId,
    );
    await _unitOfWork.runInTransaction((transaction) async {
      final review = await transaction.getCountReview(context.scope, countId);
      if (review == null) {
        throw const CashApplicationException('Count variance review not found.');
      }
      if (review.status != CashCountReviewStatus.pending) {
        throw const CashApplicationException('Count variance review is already terminal.');
      }
      if (review.count.variance.coefficient == BigInt.zero) {
        throw const CashApplicationException('A zero-variance count requires no review.');
      }
      if (review.count.countedBy == context.actorId) {
        throw const CashApplicationException('The counter cannot review their own count.');
      }
      if (disposition == CashCountReviewStatus.approvedForAdjustment) {
        final policy = _varianceApprovalPolicy;
        if (policy == null) {
          throw const CashApplicationException('No variance approval-limit policy is configured.');
        }
        await policy.authorizeVariance(context: context, count: review.count);
      }
      await transaction.appendCountReviewDecision(
        CashCountReviewDecision(
          scope: context.scope,
          countId: countId,
          expectedReviewRevision: review.revision,
          status: disposition,
          actorId: context.actorId,
          reason: _required(reason, 'reason'),
          occurredAt: _clock.now(),
        ),
      );
    });
  }


  /// Applies an approved count variance as one immutable Cash adjustment.
  ///
  /// The review approval is not itself a movement. This command re-reads the
  /// approved review and current account revision inside the same unit of work.
  /// Stable source and idempotency identities make retries safe.
  Future<CashAppendReceipt> applyApprovedCountVariance({
    required String countId,
    required String reason,
  }) async {
    final context = await _contextProvider.resolve();
    await _accessPolicy.authorize(
      context: context,
      permission: CashPermission.countAdjustmentApply,
      resourceId: countId,
    );
    return _unitOfWork.runInTransaction((transaction) async {
      final review = await transaction.getCountReview(context.scope, countId);
      if (review == null) {
        throw const CashApplicationException('Count variance review not found.');
      }
      if (review.status != CashCountReviewStatus.approvedForAdjustment) {
        throw const CashApplicationException(
          'Only an approved count variance can be adjusted.',
        );
      }
      final variance = review.count.variance;
      if (variance.coefficient == BigInt.zero) {
        throw const CashApplicationException('A zero-variance count cannot be adjusted.');
      }
      final account = await transaction.getAccount(
        context.scope,
        review.count.accountId,
      );
      final balance = await transaction.getBalance(
        context.scope,
        review.count.accountId,
      );
      if (account == null || balance == null) {
        throw const CashApplicationException('Counted cash account no longer exists.');
      }
      if (!account.canAcceptMovements) {
        throw const CashApplicationException('Counted cash account is not active.');
      }
      if (account.currency != variance.currency ||
          balance.balance.currency != variance.currency) {
        throw const CashApplicationException('Count variance currency mismatch.');
      }
      final approvedAt = review.lastReviewedAt;
      if (approvedAt == null) {
        throw const CashApplicationException(
          'Approved count review is missing its decision timestamp.',
        );
      }
      final amount = variance.abs();
      final movement = CashMovement(
        movementId: 'cash-count-variance-adjustment:$countId',
        scope: context.scope,
        kind: CashMovementKind.adjustment,
        amount: amount,
        toAccountId: variance.coefficient.isPositive
            ? review.count.accountId
            : null,
        fromAccountId: variance.coefficient.isNegative
            ? review.count.accountId
            : null,
        adjustmentDirection: variance.coefficient.isPositive
            ? CashAdjustmentDirection.increase
            : CashAdjustmentDirection.decrease,
        source: CashSourceReference(
          system: 'alhambra_finance_cash',
          type: 'count_variance_review',
          id: countId,
          version: review.revision,
        ),
        idempotencyKey: 'cash-count-variance-adjustment:$countId',
        actorId: context.actorId,
        reason: _required(reason, 'reason'),
        occurredAt: approvedAt,
        recordedAt: approvedAt,
      );
      return transaction.appendMovement(
        movement,
        expectedAccountRevisions: {
          review.count.accountId: balance.accountRevision,
        },
      );
    });
  }

  void _requireScope(CashExecutionContext context, CashScope requested) {
    if (context.scope != requested) {
      throw const CashApplicationException(
        'Command scope does not match authenticated scope.',
      );
    }
  }

  String _required(String value, String field) {
    if (value.trim().isEmpty) {
      throw CashApplicationException('$field must not be blank.');
    }
    return value.trim();
  }
}

final class CashApplicationException implements Exception {
  const CashApplicationException(this.message);

  final String message;

  @override
  String toString() => 'CashApplicationException: $message';
}
