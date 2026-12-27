import 'package:alhambra_accounting/alhambra_accounting.dart' show JournalSide, JournalSource;

export 'package:alhambra_accounting/alhambra_accounting.dart' show JournalSide, JournalSource;

/// Legacy double-based journal line retained for compatibility only.
class JournalLineDraft {
  final String accountId, accountName;
  final JournalSide side;
  final double amount;
  final String? memo;
  const JournalLineDraft({required this.accountId, required this.accountName, required this.side, required this.amount, this.memo});
  factory JournalLineDraft.fromJson(Map<String, dynamic> json) => JournalLineDraft(accountId: json['accountId'] as String, accountName: json['accountName'] as String, side: json['side'] == 'credit' ? JournalSide.credit : JournalSide.debit, amount: (json['amount'] as num).toDouble(), memo: json['memo'] as String?);
  Map<String, dynamic> toJson() => {'accountId': accountId, 'accountName': accountName, 'side': side.name, 'amount': amount, 'memo': memo};
}

/// Legacy double-based journal draft retained for compatibility only.
class JournalDraft {
  final String id;
  final DateTime date;
  final String reference, description;
  final JournalSource source;
  final List<JournalLineDraft> lines;
  const JournalDraft({required this.id, required this.date, required this.reference, required this.description, required this.source, required this.lines});
  factory JournalDraft.fromJson(Map<String, dynamic> json) {
    final rawLines = json['lines'] as Iterable? ?? const [];
    final sources = JournalSource.values.where((value) => value.name == json['source']);
    return JournalDraft(id: json['id'] as String, date: DateTime.parse(json['date'] as String), reference: json['reference'] as String, description: json['description'] as String, source: sources.isEmpty ? JournalSource.manualAdjustment : sources.first, lines: [for (final raw in rawLines) JournalLineDraft.fromJson(Map<String, dynamic>.from(raw as Map))]);
  }
  double get debitTotal => lines.where((line) => line.side == JournalSide.debit).fold(0.0, (sum, line) => sum + line.amount);
  double get creditTotal => lines.where((line) => line.side == JournalSide.credit).fold(0.0, (sum, line) => sum + line.amount);
  double get difference => debitTotal - creditTotal;
  Map<String, dynamic> toJson() => {'id': id, 'date': date.toIso8601String(), 'reference': reference, 'description': description, 'source': source.name, 'lines': lines.map((line) => line.toJson()).toList()};
}
