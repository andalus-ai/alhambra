import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:ky_money/ky_money.dart';

import 'journal_entry.dart';

/// Immutable exact-money ledger line. Amounts are always positive; side carries
/// debit/credit semantics. Currency is explicit in every Money value.
final class ExactLedgerPostingLine {
  ExactLedgerPostingLine({
    required this.id,
    required this.accountId,
    required this.accountName,
    required this.side,
    required this.amount,
    this.memo,
  }) {
    if (id.trim().isEmpty || accountId.trim().isEmpty) {
      throw ArgumentError('Ledger line and account IDs are required.');
    }
    if (amount.coefficient <= BigInt.zero) {
      throw ArgumentError.value(amount, 'amount', 'Must be positive.');
    }
  }

  final String id;
  final String accountId;
  final String accountName;
  final JournalSide side;
  final Money amount;
  final String? memo;

  Map<String, Object?> toJson() => {
    'id': id,
    'accountId': accountId,
    'accountName': accountName,
    'side': side.name,
    'amount': amount.toJson(),
    if (memo != null) 'memo': memo,
  };

  factory ExactLedgerPostingLine.fromJson(Map<String, Object?> json) {
    final rawAmount = json['amount'];
    if (rawAmount is! Map) {
      throw const FormatException('Exact ledger amount must be a Money object.');
    }
    final side = switch (json['side']) {
      'debit' => JournalSide.debit,
      'credit' => JournalSide.credit,
      final value => throw FormatException('Unknown ledger side: $value'),
    };
    return ExactLedgerPostingLine(
      id: json['id'] as String,
      accountId: json['accountId'] as String,
      accountName: json['accountName'] as String,
      side: side,
      amount: Money.fromJson(Map<String, Object?>.from(rawAmount)),
      memo: json['memo'] as String?,
    );
  }
}

/// Immutable posted ledger record with exact amounts and a versioned payload.
final class ExactLedgerPosting {
  static const schemaVersion = 1;

  ExactLedgerPosting({
    required this.id,
    required this.journalId,
    required this.entryDate,
    required this.postedAt,
    required this.reference,
    required this.description,
    required this.source,
    required Iterable<ExactLedgerPostingLine> lines,
  }) : lines = List.unmodifiable(lines) {
    if (id.trim().isEmpty || journalId.trim().isEmpty ||
        reference.trim().isEmpty || description.trim().isEmpty) {
      throw ArgumentError('Posting identity and journal metadata are required.');
    }
    if (this.lines.length < 2) {
      throw ArgumentError('A posted ledger record requires at least two lines.');
    }
    final currency = this.lines.first.amount.currency;
    for (final line in this.lines) {
      if (line.amount.currency != currency) {
        throw ArgumentError('A single-currency posting cannot contain mixed currencies.');
      }
    }
    if (!isBalanced) throw ArgumentError('Exact ledger posting must balance.');
  }

  final String id;
  final String journalId;
  final DateTime entryDate;
  final DateTime postedAt;
  final String reference;
  final String description;
  final JournalSource source;
  final List<ExactLedgerPostingLine> lines;

  Money get _zero => Money.zero(lines.first.amount.currency);
  Money get debitTotal => lines.where((l) => l.side == JournalSide.debit)
      .fold(_zero, (sum, line) => sum.add(line.amount));
  Money get creditTotal => lines.where((l) => l.side == JournalSide.credit)
      .fold(_zero, (sum, line) => sum.add(line.amount));
  bool get isBalanced => debitTotal.compareTo(creditTotal) == 0;

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'id': id,
    'journalId': journalId,
    'entryDate': entryDate.toUtc().toIso8601String(),
    'postedAt': postedAt.toUtc().toIso8601String(),
    'reference': reference,
    'description': description,
    'source': source.name,
    'lines': lines.map((line) => line.toJson()).toList(growable: false),
  };

  factory ExactLedgerPosting.fromJson(Map<String, Object?> json) {
    if (json['schemaVersion'] != schemaVersion) {
      throw FormatException('Unsupported exact ledger schema: ${json['schemaVersion']}');
    }
    final rawLines = json['lines'];
    if (rawLines is! List) throw const FormatException('Ledger lines must be a list.');
    final sourceValue = json['source'];
    final sources = JournalSource.values.where((source) => source.name == sourceValue);
    if (sources.isEmpty) throw FormatException('Unknown journal source: $sourceValue');
    return ExactLedgerPosting(
      id: json['id'] as String,
      journalId: json['journalId'] as String,
      entryDate: DateTime.parse(json['entryDate'] as String),
      postedAt: DateTime.parse(json['postedAt'] as String),
      reference: json['reference'] as String,
      description: json['description'] as String,
      source: sources.first,
      lines: rawLines.map((raw) {
        if (raw is! Map) throw const FormatException('Ledger line must be an object.');
        return ExactLedgerPostingLine.fromJson(Map<String, Object?>.from(raw));
      }),
    );
  }

  /// SHA-256 over canonical JSON. Map keys are sorted recursively; line order
  /// is retained. Generated posting IDs and timestamps are excluded so callers
  /// can fingerprint the source payload before generating a posting ID.
  String get contentFingerprint {
    final payload = Map<String, Object?>.from(toJson())
      ..remove('id')
      ..remove('postedAt');
    return sha256.convert(utf8.encode(_canonicalJson(payload))).toString();
  }
}

String _canonicalJson(Object? value) {
  if (value is Map) {
    final keys = value.keys.cast<String>().toList()..sort();
    return '{${keys.map((key) => '${jsonEncode(key)}:${_canonicalJson(value[key])}').join(',')}}';
  }
  if (value is List) return '[${value.map(_canonicalJson).join(',')}]';
  return jsonEncode(value);
}
