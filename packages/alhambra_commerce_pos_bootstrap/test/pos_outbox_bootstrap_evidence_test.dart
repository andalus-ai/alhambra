import 'package:alhambra_commerce_pos_bootstrap/alhambra_commerce_pos_bootstrap.dart';
import 'package:test/test.dart';

void main() {
  final completeAbsent = [
    for (final kind in POSOutboxBootstrapEvidenceKind.values)
      POSOutboxBootstrapEvidenceObservation(
        kind: kind,
        status: POSOutboxBootstrapEvidenceStatus.absent,
      ),
  ];

  test('classifies only complete atomic all-absent inventory as new', () {
    final inventory = POSOutboxBootstrapEvidenceInventory(
      observations: completeAbsent,
      inspectionWasAtomic: true,
    );

    expect(
      classifyPOSOutboxBootstrapEvidence(inventory),
      POSOutboxBootstrapEvidenceClassification.newStore,
    );
  });

  test('missing evidence is unknown, not new', () {
    final inventory = POSOutboxBootstrapEvidenceInventory(
      observations: completeAbsent.take(completeAbsent.length - 1),
      inspectionWasAtomic: true,
    );

    expect(
      classifyPOSOutboxBootstrapEvidence(inventory),
      POSOutboxBootstrapEvidenceClassification.unknown,
    );
  });

  test('unknown evidence is unknown, not new', () {
    final inventory = POSOutboxBootstrapEvidenceInventory(
      observations: [
        ...completeAbsent.take(completeAbsent.length - 1),
        const POSOutboxBootstrapEvidenceObservation(
          kind: POSOutboxBootstrapEvidenceKind.priorStoreOrKeyMetadata,
          status: POSOutboxBootstrapEvidenceStatus.unknown,
        ),
      ],
      inspectionWasAtomic: true,
    );

    expect(
      classifyPOSOutboxBootstrapEvidence(inventory),
      POSOutboxBootstrapEvidenceClassification.unknown,
    );
  });

  test('non-atomic all-absent observations are unknown', () {
    final inventory = POSOutboxBootstrapEvidenceInventory(
      observations: completeAbsent,
      inspectionWasAtomic: false,
    );

    expect(
      classifyPOSOutboxBootstrapEvidence(inventory),
      POSOutboxBootstrapEvidenceClassification.unknown,
    );
  });

  test('any positive evidence classifies as existing, even if another is unknown', () {
    final observations = [
      ...completeAbsent.take(completeAbsent.length - 2),
      const POSOutboxBootstrapEvidenceObservation(
        kind: POSOutboxBootstrapEvidenceKind.restoredBackupProvenance,
        status: POSOutboxBootstrapEvidenceStatus.present,
      ),
      const POSOutboxBootstrapEvidenceObservation(
        kind: POSOutboxBootstrapEvidenceKind.priorStoreOrKeyMetadata,
        status: POSOutboxBootstrapEvidenceStatus.unknown,
      ),
    ];
    final inventory = POSOutboxBootstrapEvidenceInventory(
      observations: observations,
      inspectionWasAtomic: false,
    );

    expect(
      classifyPOSOutboxBootstrapEvidence(inventory),
      POSOutboxBootstrapEvidenceClassification.existingStore,
    );
  });

  test('existing empty database is positive evidence', () {
    final observations = [
      ...completeAbsent.where(
        (item) => item.kind != POSOutboxBootstrapEvidenceKind.database,
      ),
      const POSOutboxBootstrapEvidenceObservation(
        kind: POSOutboxBootstrapEvidenceKind.database,
        status: POSOutboxBootstrapEvidenceStatus.present,
      ),
    ];
    final inventory = POSOutboxBootstrapEvidenceInventory(
      observations: observations,
      inspectionWasAtomic: true,
    );

    expect(
      classifyPOSOutboxBootstrapEvidence(inventory),
      POSOutboxBootstrapEvidenceClassification.existingStore,
    );
  });

  test('rejects duplicate evidence kinds', () {
    expect(
      () => POSOutboxBootstrapEvidenceInventory(
        observations: [
          ...completeAbsent,
          completeAbsent.first,
        ],
        inspectionWasAtomic: true,
      ),
      throwsArgumentError,
    );
  });
}
