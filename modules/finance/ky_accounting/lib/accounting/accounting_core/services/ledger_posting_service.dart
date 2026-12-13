import 'package:uuid/uuid.dart';

import '../../models/financial_period_close.dart';
import '../models/accounting_account.dart';
import '../models/journal_entry.dart';
import '../models/ledger_posting.dart';
import '../models/posting_validation.dart';

typedef AccountingClock = DateTime Function();
typedef AccountingIdGenerator = String Function();

class LedgerPostingException implements Exception {
  final List<String> issues;

  const LedgerPostingException(this.issues);

  @override
  String toString() => 'LedgerPostingException: ${issues.join(', ')}';
}

class LedgerPostingService {
  final AccountingClock now;
  final AccountingIdGenerator nextId;
  final double tolerance;

  LedgerPostingService({
    AccountingClock? now,
    AccountingIdGenerator? nextId,
    this.tolerance = 0.01,
  }) : now = now ?? DateTime.now,
       nextId = nextId ?? const Uuid().v4;

  /// Validates a draft before constructing a posting.
  ///
  /// [period] is optional for backwards compatibility with existing callers.
  /// Production posting boundaries should always supply the authoritative
  /// period record loaded inside the same durable transaction as the posting.
  /// This in-memory service is not an authorization, concurrency, or
  /// persistence boundary.
  PostingValidationResult validate(
    JournalDraft draft,
    List<AccountingAccount> chartOfAccounts, {
    FinancialPeriodCloseRecord? period,
  }) {
    final issues = <String>[];
    final accountById = <String, AccountingAccount>{};
    final duplicateAccountIds = <String>{};
    for (final account in chartOfAccounts) {
      if (accountById.containsKey(account.id)) {
        duplicateAccountIds.add(account.id);
      } else {
        accountById[account.id] = account;
      }
    }

    if (draft.id.trim().isEmpty) {
      issues.add('Journal ID is required');
    }
    if (draft.reference.trim().isEmpty) {
      issues.add('Reference is required');
    }
    if (draft.description.trim().isEmpty) {
      issues.add('Description is required');
    }
    if (draft.lines.length < 2) {
      issues.add('At least two journal lines are required');
    }

    if (period != null) {
      if (period.periodStart == null || period.periodEnd == null) {
        issues.add('Financial period start and end dates are required for posting');
      } else if (period.periodStart!.isAfter(period.periodEnd!)) {
        issues.add('Financial period start date must not be after its end date');
      }
      if (period.status == FinancialPeriodCloseStatus.closed) {
        issues.add('Posting is not allowed in a closed financial period');
      }
      if (!period.covers(draft.date)) {
        issues.add('Journal date is outside the selected financial period');
      }
    }

    for (final accountId in duplicateAccountIds) {
      issues.add('Account ID is ambiguous: $accountId');
    }

    for (final line in draft.lines) {
      if (line.accountId.trim().isEmpty) {
        issues.add('Account ID is required for ${line.accountName}');
      }
      final account = accountById[line.accountId];
      if (account == null) {
        issues.add('Account not found: ${line.accountName}');
      } else {
        if (!account.isActive) {
          issues.add('Account is inactive: ${account.name}');
        }
        if (!account.allowPosting) {
          issues.add('Account does not allow posting: ${account.name}');
        }
      }

      if (!line.amount.isFinite || line.amount <= 0) {
        issues.add('Amount must be finite and greater than zero for ${line.accountName}');
      }
    }

    final difference = (draft.debitTotal - draft.creditTotal).abs();
    if (difference > tolerance) {
      issues.add('Debits and credits must balance');
    }

    return PostingValidationResult(
      debitTotal: draft.debitTotal,
      creditTotal: draft.creditTotal,
      issues: List.unmodifiable(issues),
    );
  }

  LedgerPosting post(
    JournalDraft draft,
    List<AccountingAccount> chartOfAccounts, {
    FinancialPeriodCloseRecord? period,
  }) {
    final validation = validate(
      draft,
      chartOfAccounts,
      period: period,
    );
    if (!validation.isValid) {
      throw LedgerPostingException(validation.issues);
    }

    final postingId = nextId();
    return LedgerPosting(
      id: postingId,
      journalId: draft.id,
      entryDate: draft.date,
      postedAt: now(),
      reference: draft.reference.trim(),
      description: draft.description.trim(),
      source: draft.source,
      lines: [
        for (var index = 0; index < draft.lines.length; index++)
          LedgerPostingLine(
            id: '$postingId-${index + 1}',
            accountId: draft.lines[index].accountId,
            accountName: draft.lines[index].accountName,
            side: draft.lines[index].side,
            amount: draft.lines[index].amount,
            memo: draft.lines[index].memo,
          ),
      ],
    );
  }
}
