import 'package:alhambra_commerce_pos_bootstrap/alhambra_commerce_pos_bootstrap.dart';
import 'package:test/test.dart';

final class _FakeEvidenceSource implements POSOutboxBootstrapEvidenceSource {
  _FakeEvidenceSource(this.kind, this.inspectResult);

  @override
  final POSOutboxBootstrapEvidenceKind kind;

  final Future<POSOutboxBootstrapEvidenceStatus> Function(
    POSOutboxBootstrapScope scope,
  ) inspectResult;

  @override
  Future<POSOutboxBootstrapEvidenceStatus> inspect(
    POSOutboxBootstrapScope trustedScope,
  ) => inspectResult(trustedScope);
}

void main() {
  final scope = POSOutboxBootstrapScope(tenantId: 'tenant-1', storeId: 'store-1');

  test('collects source observations in declared order and exact scope', () async {
    final inspected = <POSOutboxBootstrapEvidenceKind>[];
    final collector = POSOutboxBootstrapEvidenceCollector(
      sources: [
        _FakeEvidenceSource(
          POSOutboxBootstrapEvidenceKind.database,
          (receivedScope) async {
            expect(receivedScope, scope);
            inspected.add(POSOutboxBootstrapEvidenceKind.database);
            return POSOutboxBootstrapEvidenceStatus.present;
          },
        ),
        _FakeEvidenceSource(
          POSOutboxBootstrapEvidenceKind.manifest,
          (receivedScope) async {
            expect(receivedScope, scope);
            inspected.add(POSOutboxBootstrapEvidenceKind.manifest);
            return POSOutboxBootstrapEvidenceStatus.absent;
          },
        ),
      ],
    );
    final inventory = await collector.collect(scope);
    expect(inspected, [
      POSOutboxBootstrapEvidenceKind.database,
      POSOutboxBootstrapEvidenceKind.manifest,
    ]);
    expect(inventory.observations.map((item) => item.kind), inspected);
    expect(inventory.inspectionWasAtomic, isFalse);
    expect(classifyPOSOutboxBootstrapEvidence(inventory),
        POSOutboxBootstrapEvidenceClassification.existingStore);
  });

  test('maps a thrown source inspection to unknown and continues', () async {
    var secondSourceInspected = false;
    final collector = POSOutboxBootstrapEvidenceCollector(
      sources: [
        _FakeEvidenceSource(
          POSOutboxBootstrapEvidenceKind.database,
          (_) async => throw StateError('private storage detail'),
        ),
        _FakeEvidenceSource(
          POSOutboxBootstrapEvidenceKind.manifest,
          (_) async {
            secondSourceInspected = true;
            return POSOutboxBootstrapEvidenceStatus.present;
          },
        ),
      ],
    );
    final inventory = await collector.collect(scope);
    expect(secondSourceInspected, isTrue);
    expect(inventory.observations.first.status,
        POSOutboxBootstrapEvidenceStatus.unknown);
    expect(inventory.observations.last.status,
        POSOutboxBootstrapEvidenceStatus.present);
    expect(classifyPOSOutboxBootstrapEvidence(inventory),
        POSOutboxBootstrapEvidenceClassification.existingStore);
  });

  test('does not turn incomplete all-absent observations into new store', () async {
    final collector = POSOutboxBootstrapEvidenceCollector(
      sources: [
        _FakeEvidenceSource(
          POSOutboxBootstrapEvidenceKind.database,
          (_) async => POSOutboxBootstrapEvidenceStatus.absent,
        ),
      ],
    );
    final inventory = await collector.collect(scope);
    expect(inventory.inspectionWasAtomic, isFalse);
    expect(classifyPOSOutboxBootstrapEvidence(inventory),
        POSOutboxBootstrapEvidenceClassification.unknown);
  });

  test('complete all-absent observations remain non-atomic', () async {
    final collector = POSOutboxBootstrapEvidenceCollector(
      sources: [
        for (final kind in POSOutboxBootstrapEvidenceKind.values)
          _FakeEvidenceSource(
            kind,
            (_) async => POSOutboxBootstrapEvidenceStatus.absent,
          ),
      ],
    );
    final inventory = await collector.collect(scope);
    expect(inventory.observations,
        hasLength(POSOutboxBootstrapEvidenceKind.values.length));
    expect(inventory.inspectionWasAtomic, isFalse);
    expect(classifyPOSOutboxBootstrapEvidence(inventory),
        POSOutboxBootstrapEvidenceClassification.unknown);
  });

  test('rejects duplicate source kinds at construction', () {
    expect(
      () => POSOutboxBootstrapEvidenceCollector(
        sources: [
          _FakeEvidenceSource(POSOutboxBootstrapEvidenceKind.database,
              (_) async => POSOutboxBootstrapEvidenceStatus.absent),
          _FakeEvidenceSource(POSOutboxBootstrapEvidenceKind.database,
              (_) async => POSOutboxBootstrapEvidenceStatus.absent),
        ],
      ),
      throwsArgumentError,
    );
  });
}