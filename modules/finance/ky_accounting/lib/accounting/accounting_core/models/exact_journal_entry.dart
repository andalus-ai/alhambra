import 'package:ky_money/ky_money.dart';

import 'journal_entry.dart';

/// Exact-money journal line for the versioned Accounting posting path.
/// Legacy JournalLineDraft remains available for compatibility.
final class ExactJournalLineDraft {
  ExactJournalLineDraft({required this.accountId, required this.accountName, required this.side, required this.amount, this.memo}) {
    if (accountId.trim().isEmpty) throw ArgumentError.value(accountId, 'accountId', 'Must not be blank.');
    if (amount.coefficient <= BigInt.zero) throw ArgumentError.value(amount, 'amount', 'Must be positive.');
  }
  final String accountId;
  final String accountName;
  final JournalSide side;
  final Money amount;
  final String? memo;

  Map<String, Object?> toJson() => {
    'accountId': accountId, 'accountName': accountName, 'side': side.name,
    'amount': amount.toJson(), if (memo != null) 'memo': memo,
  };

  factory ExactJournalLineDraft.fromJson(Map<String, Object?> json) {
    final rawAmount = json['amount'];
    if (rawAmount is! Map) throw const FormatException('Exact journal line amount must be a Money object.');
    final sideValue = json['side'];
    final side = switch (sideValue) {
      'debit' => JournalSide.debit,
      'credit' => JournalSide.credit,
      _ => throw FormatException('Unknown exact journal side: $sideValue'),
    };
    return ExactJournalLineDraft(
      accountId: json['accountId'] as String,
      accountName: json['accountName'] as String,
      side: side,
      amount: Money.fromJson(Map<String, Object?>.from(rawAmount)),
      memo: json['memo'] as String?,
    );
  }
}

/// Versioned, currency-consistent journal draft using Money exclusively.
final class ExactJournalDraft {
  static const schemaVersion = 1;

  ExactJournalDraft({required this.id, required this.date, required this.reference, required this.description, required this.source, required Iterable<ExactJournalLineDraft> lines})
      : lines = List.unmodifiable(lines) {
    if (id.trim().isEmpty || reference.trim().isEmpty || description.trim().isEmpty) {
      throw ArgumentError('Journal ID, reference and description are required.');
    }
    if (this.lines.length < 2) throw ArgumentError('An exact journal draft requires at least two lines.');
    final currency = this.lines.first.amount.currency;
    for (final line in this.lines) {
      if (line.amount.currency != currency) throw ArgumentError('All lines in an exact journal draft must use the same currency.');
    }
  }

  final String id;
  final DateTime date;
  final String reference;
  final String description;
  final JournalSource source;
  final List<ExactJournalLineDraft> lines;

  Money get currencyZero => Money.zero(lines.first.amount.currency);
  Money get debitTotal => lines.where((line) => line.side == JournalSide.debit).fold(currencyZero, (total, line) => total.add(line.amount));
  Money get creditTotal => lines.where((line) => line.side == JournalSide.credit).fold(currencyZero, (total, line) => total.add(line.amount));
  Money get difference => debitTotal.subtract(creditTotal);
  bool get isBalanced => difference.coefficient == BigInt.zero;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion, 'id': id, 'date': date.toIso8601String(),
    'reference': reference, 'description': description, 'source': source.name,
    'lines': lines.map((line) => line.toJson()).toList(growable: false),
  };

  factory ExactJournalDraft.fromJson(Map<String, Object?> json) {
    if (json['schemaVersion'] != schemaVersion) throw FormatException('Unsupported exact journal schema version: ${json['schemaVersion']}');
    final rawLines = json['lines'];
    if (rawLines is! List) throw const FormatException('Exact journal lines must be a list.');
    final sourceValue = json['source'];
    final matchingSources = JournalSource.values.where((value) => value.name == sourceValue);
    if (matchingSources.isEmpty) throw FormatException('Unknown exact journal source: $sourceValue');
    return ExactJournalDraft(
      id: json['id'] as String,
      date: DateTime.parse(json['date'] as String),
      reference: json['reference'] as String,
      description: json['description'] as String,
      source: matchingSources.first,
      lines: rawLines.map((raw) {
        if (raw is! Map) throw const FormatException('Exact journal line must be an object.');
        return ExactJournalLineDraft.fromJson(Map<String, Object?>.from(raw));
      }),
    );
  }
}
