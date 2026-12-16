import '../ports/exact_accounting_posting_transaction.dart';
import '../ports/exact_posting_context_transaction.dart';
import 'exact_posting_coordinator.dart';

/// Validates exact postings using records read through the active persistence
/// transaction. No cache or in-memory fallback is provided.
final class AuthoritativeExactPostingContextValidator
    implements ExactPostingContextValidator {
  const AuthoritativeExactPostingContextValidator();

  @override
  Future<ExactPostingRejection?> validate(
    ExactAccountingPostingTransaction transaction,
    ExactPostingCommand command,
  ) async {
    if (transaction is! ExactPostingContextTransaction) {
      return const ExactPostingRejection(
        ExactPostingFailureCode.validationFailed,
        'The persistence transaction cannot read authoritative account and period context.',
      );
    }

    final source = command.source;
    final currency = command.posting.lines.first.amount.currency.value;
    final checkedAccounts = <String>{};

    for (final line in command.posting.lines) {
      if (!checkedAccounts.add(line.accountId)) continue;
      final account = await transaction.findPostingAccount(
        tenantId: source.tenantId,
        companyId: source.companyId,
        accountId: line.accountId,
      );
      if (account == null) {
        return ExactPostingRejection(
          ExactPostingFailureCode.validationFailed,
          'Account ${line.accountId} does not exist in the posting company.',
        );
      }
      if (!account.isActive) {
        return ExactPostingRejection(
          ExactPostingFailureCode.validationFailed,
          'Account ${account.id} is inactive.',
        );
      }
      if (!account.allowPosting) {
        return ExactPostingRejection(
          ExactPostingFailureCode.validationFailed,
          'Account ${account.id} does not allow direct posting.',
        );
      }
      if (account.currencyCode.trim().toUpperCase() != currency) {
        return ExactPostingRejection(
          ExactPostingFailureCode.validationFailed,
          'Account ${account.id} currency does not match posting currency $currency.',
        );
      }
    }

    final period = await transaction.findPostingPeriod(
      tenantId: source.tenantId,
      companyId: source.companyId,
      entryDate: command.posting.entryDate,
    );
    if (period == null) {
      return const ExactPostingRejection(
        ExactPostingFailureCode.validationFailed,
        'No authoritative financial period covers the posting date.',
      );
    }
    if (period.periodStart == null || period.periodEnd == null ||
        period.periodStart!.isAfter(period.periodEnd!)) {
      return const ExactPostingRejection(
        ExactPostingFailureCode.validationFailed,
        'The financial period has invalid date boundaries.',
      );
    }
    if (period.status.name == 'closed') {
      return const ExactPostingRejection(
        ExactPostingFailureCode.validationFailed,
        'Posting is not allowed in a closed financial period.',
      );
    }
    if (!period.covers(command.posting.entryDate)) {
      return const ExactPostingRejection(
        ExactPostingFailureCode.validationFailed,
        'Posting date is outside the authoritative financial period.',
      );
    }
    return null;
  }
}
