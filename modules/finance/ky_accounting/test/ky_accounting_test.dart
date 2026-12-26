import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/ky_accounting.dart';

void main() {
  test('public accounting barrel exposes exact posting contracts', () {
    expect(ExactJournalDraft, isA<Type>());
    expect(ExactLedgerPosting, isA<Type>());
    expect(DefaultExactPostingCoordinator, isA<Type>());
  });
}
