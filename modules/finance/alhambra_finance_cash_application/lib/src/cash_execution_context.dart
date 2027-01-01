import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';

final class CashExecutionContext {
  const CashExecutionContext({required this.scope, required this.actorId, required this.correlationId});
  final CashScope scope;
  final String actorId;
  final String correlationId;
}

abstract interface class CashExecutionContextProvider {
  Future<CashExecutionContext> resolve();
}

enum CashPermission {
  accountCreate,
  accountRead,
  accountManage,
  movementAppend,
  countRecord,
  countReviewApprove,
  countReviewReject,
  countAdjustmentApply,
}

abstract interface class CashAccessPolicy {
  Future<void> authorize({required CashExecutionContext context, required CashPermission permission, String? resourceId});
}

/// Host policy evaluates monetary approval limits, escalation bands and any
/// additional approval requirements. It must fail closed when no policy exists.
abstract interface class CashVarianceApprovalPolicy {
  Future<void> authorizeVariance({
    required CashExecutionContext context,
    required CashCount count,
  });
}

abstract interface class CashClock {
  DateTime now();
}

final class SystemCashClock implements CashClock {
  const SystemCashClock();
  @override
  DateTime now() => DateTime.now().toUtc();
}
