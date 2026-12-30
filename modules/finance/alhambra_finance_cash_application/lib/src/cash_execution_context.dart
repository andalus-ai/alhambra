import 'package:alhambra_finance_cash/alhambra_finance_cash.dart';

/// Authenticated execution identity resolved by the host, never from a command
/// payload or a client-supplied tenant identifier.
final class CashExecutionContext {
  const CashExecutionContext({
    required this.scope,
    required this.actorId,
    required this.correlationId,
  });

  final CashScope scope;
  final String actorId;
  final String correlationId;
}

/// Resolves tenant/legal-entity scope from the host's authenticated request.
abstract interface class CashExecutionContextProvider {
  Future<CashExecutionContext> resolve();
}

enum CashPermission {
  accountCreate,
  accountRead,
  accountManage,
  movementAppend,
  countRecord,
}

/// Host-owned authorization boundary. Implementations must evaluate the
/// authenticated principal and the requested scoped resource.
abstract interface class CashAccessPolicy {
  Future<void> authorize({
    required CashExecutionContext context,
    required CashPermission permission,
    String? resourceId,
  });
}

/// Application clock abstraction makes audit timestamps deterministic in tests.
abstract interface class CashClock {
  DateTime now();
}

final class SystemCashClock implements CashClock {
  const SystemCashClock();

  @override
  DateTime now() => DateTime.now().toUtc();
}
