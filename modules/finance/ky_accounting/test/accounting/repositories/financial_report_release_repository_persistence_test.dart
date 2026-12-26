import 'package:flutter_test/flutter_test.dart';
import 'package:ky_accounting/accounting/accounting_core/ports/finance_snapshot_storage.dart';
import 'package:ky_accounting/accounting/repositories/local_financial_report_release_distribution_repository.dart';
import 'package:ky_accounting/accounting/repositories/local_financial_report_release_signoff_repository.dart';

class _RecordingSnapshotStore implements FinanceSnapshotStore {
  int writeCount = 0;
  final snapshots = <Map<String, dynamic>>[];
  final Map<String, dynamic>? readValue = {
    'schemaVersion': 1,
    'resolutionsByPeriod': <String, dynamic>{},
    'auditEvents': <dynamic>[],
  };

  @override
  Future<Map<String, dynamic>?> read() async => readValue;

  @override
  Future<void> write(Map<String, dynamic> snapshot) async {
    writeCount++;
    snapshots.add(snapshot);
  }
}

void main() {
  group('report-release repository persistence ownership', () {
    test('sign-off mutations do not start hidden writes', () async {
      final store = _RecordingSnapshotStore();
      final repository = LocalFinancialReportReleaseSignOffRepository(
        store: store,
      );

      repository.clear();
      await repository.hydrate();
      await Future<void>.delayed(Duration.zero);
      expect(store.writeCount, 0);

      await repository.persist();
      expect(store.writeCount, 1);
      expect(store.snapshots.single.keys, containsAll([
        'schemaVersion',
        'resolutionsByPeriod',
        'auditEvents',
      ]));
    });

    test('distribution mutations do not start hidden writes', () async {
      final store = _RecordingSnapshotStore();
      final repository = LocalFinancialReportReleaseDistributionRepository(
        store: store,
      );

      repository.clear();
      await Future<void>.delayed(Duration.zero);
      expect(store.writeCount, 0);

      await repository.persist();
      expect(store.writeCount, 1);
      expect(store.snapshots.single.keys, containsAll([
        'schemaVersion',
        'resolutionsByPeriod',
        'auditEvents',
      ]));
    });
  });
}
