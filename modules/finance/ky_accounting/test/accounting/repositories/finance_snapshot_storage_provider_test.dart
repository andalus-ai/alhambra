import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/repositories/finance_snapshot_storage_provider.dart';
import 'package:ky_accounting/accounting/repositories/journal_approval_repository_provider.dart';
import 'package:ky_accounting/accounting/repositories/posted_ledger_repository_provider.dart';
import 'package:ky_accounting/ky_accounting.dart';

class _FakeSnapshotStore implements FinanceSnapshotStore {
  Map<String, dynamic>? value;

  @override
  Future<Map<String, dynamic>?> read() async => value;

  @override
  Future<void> write(Map<String, dynamic> snapshot) async {
    value = snapshot;
  }
}

class _FakeSnapshotStorage implements FinanceSnapshotStorage {
  @override
  FinanceSnapshotScope get scope => FinanceSnapshotScope(
    tenantId: 'test-tenant',
    legalEntityId: 'test-company',
  );

  final requestedKeys = <String>[];
  final store = _FakeSnapshotStore();

  @override
  FinanceSnapshotStore forKey(String storageKey) {
    requestedKeys.add(storageKey);
    return store;
  }
}

void main() {
  test('Finance snapshot storage requires host injection', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      () => container.read(financeSnapshotStorageProvider),
      throwsStateError,
    );
  });

  test('posted ledger storage requires an approved host adapter', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(
      () => container.read(postedLedgerSnapshotStoreProvider),
      throwsStateError,
    );
  });

  test(
    'journal approval uses its stable snapshot key through host storage',
    () {
      final storage = _FakeSnapshotStorage();
      final container = ProviderContainer(
        overrides: [
          financeSnapshotStorageProvider.overrideWithValue(storage),
        ],
      );
      addTearDown(container.dispose);

      container.read(journalApprovalRepositoryProvider);

      expect(
        storage.requestedKeys,
        ['accounting.journal_approval.snapshot.v1'],
      );
    },
  );
}
