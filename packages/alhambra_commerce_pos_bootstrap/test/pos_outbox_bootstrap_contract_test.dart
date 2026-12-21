import 'package:alhambra_commerce_pos_bootstrap/alhambra_commerce_pos_bootstrap.dart';
import 'package:test/test.dart';

void main() {
  group('POS outbox bootstrap scope', () {
    test('requires opaque non-empty tenant and store identifiers', () {
      expect(
        () => POSOutboxBootstrapScope(tenantId: ' ', storeId: 'store'),
        throwsArgumentError,
      );
      expect(
        POSOutboxBootstrapScope(tenantId: 'tenant-1', storeId: 'store-1'),
        POSOutboxBootstrapScope(tenantId: 'tenant-1', storeId: 'store-1'),
      );
    });
  });

  group('POS outbox bootstrap journal', () {
    final scope = POSOutboxBootstrapScope(
      tenantId: 'tenant-1',
      storeId: 'store-1',
    );

    test('requires key ID and version as a valid pair', () {
      expect(
        () => POSOutboxBootstrapJournal(
          scope: scope,
          storeUuid: 'uuid-1',
          intentId: 'intent-1',
          revision: 0,
          state: POSOutboxBootstrapState.reservedNew,
          keyId: 'key-1',
        ),
        throwsArgumentError,
      );
      expect(
        () => POSOutboxBootstrapJournal(
          scope: scope,
          storeUuid: 'uuid-1',
          intentId: 'intent-1',
          revision: 0,
          state: POSOutboxBootstrapState.ready,
          keyId: 'key-1',
          keyVersion: 1,
        ).keyVersion,
        1,
      );
    });

    test('rejects invalid identity and revision', () {
      expect(
        () => POSOutboxBootstrapJournal(
          scope: scope,
          storeUuid: '',
          intentId: 'intent-1',
          revision: 0,
          state: POSOutboxBootstrapState.uninitialized,
        ),
        throwsArgumentError,
      );
    });
  });

  group('bootstrap state transitions', () {
    test('permits only the forward provisioning path', () {
      expect(
        canTransitionPOSOutboxBootstrap(
          from: POSOutboxBootstrapState.uninitialized,
          to: POSOutboxBootstrapState.reservedNew,
        ),
        isTrue,
      );
      expect(
        canTransitionPOSOutboxBootstrap(
          from: POSOutboxBootstrapState.reservedNew,
          to: POSOutboxBootstrapState.keyCreatedPendingCommit,
        ),
        isTrue,
      );
      expect(
        canTransitionPOSOutboxBootstrap(
          from: POSOutboxBootstrapState.keyCreatedPendingCommit,
          to: POSOutboxBootstrapState.ready,
        ),
        isTrue,
      );
    });

    test('existing, unknown, ready and recovery states cannot restart setup', () {
      for (final state in [
        POSOutboxBootstrapState.existing,
        POSOutboxBootstrapState.unknown,
        POSOutboxBootstrapState.ready,
        POSOutboxBootstrapState.recoveryRequired,
      ]) {
        expect(
          canTransitionPOSOutboxBootstrap(
            from: state,
            to: POSOutboxBootstrapState.reservedNew,
          ),
          isFalse,
        );
      }
    });

    test('recovery can be entered from an interrupted reserved state', () {
      expect(
        canTransitionPOSOutboxBootstrap(
          from: POSOutboxBootstrapState.keyCreatedPendingCommit,
          to: POSOutboxBootstrapState.recoveryRequired,
        ),
        isTrue,
      );
      expect(
        canTransitionPOSOutboxBootstrap(
          from: POSOutboxBootstrapState.uninitialized,
          to: POSOutboxBootstrapState.recoveryRequired,
        ),
        isFalse,
      );
    });

    test('does not permit backward or repeated transitions', () {
      expect(
        canTransitionPOSOutboxBootstrap(
          from: POSOutboxBootstrapState.ready,
          to: POSOutboxBootstrapState.reservedNew,
        ),
        isFalse,
      );
      expect(
        canTransitionPOSOutboxBootstrap(
          from: POSOutboxBootstrapState.reservedNew,
          to: POSOutboxBootstrapState.reservedNew,
        ),
        isFalse,
      );
    });
  });

  group('POS new-store reservation evidence gate', () {
    final scope = POSOutboxBootstrapScope(
      tenantId: 'tenant-1',
      storeId: 'store-1',
    );

    POSOutboxBootstrapEvidenceInventory inventory({
      bool atomic = true,
      POSOutboxBootstrapEvidenceStatus status =
          POSOutboxBootstrapEvidenceStatus.absent,
      bool omitLast = false,
    }) {
      final kinds = POSOutboxBootstrapEvidenceKind.values;
      return POSOutboxBootstrapEvidenceInventory(
        inspectionWasAtomic: atomic,
        observations: [
          for (final kind in (omitLast ? kinds.take(kinds.length - 1) : kinds))
            POSOutboxBootstrapEvidenceObservation(
              kind: kind,
              status: status,
            ),
        ],
      );
    }

    POSOutboxBootstrapReserved reservation({
      required POSOutboxBootstrapEvidenceInventory evidence,
      POSOutboxBootstrapState state = POSOutboxBootstrapState.reservedNew,
      String storeUuid = 'uuid-1',
      String intentId = 'intent-1',
      POSOutboxBootstrapScope? authorizationScope,
      String? authorizationStoreUuid,
      String? authorizationIntentId,
    }) {
      final journal = POSOutboxBootstrapJournal(
        scope: scope,
        storeUuid: storeUuid,
        intentId: intentId,
        revision: 0,
        state: state,
      );
      return POSOutboxBootstrapReserved(
        journal: journal,
        evidence: evidence,
        authorization: _TestAuthorization(
          authorizationScope ?? scope,
          authorizationStoreUuid ?? storeUuid,
          authorizationIntentId ?? intentId,
        ),
      );
    }

    test('requires a complete atomic all-absent evidence inventory', () {
      expect(
        reservation(evidence: inventory()).evidence,
        isA<POSOutboxBootstrapEvidenceInventory>(),
      );
    });

    test('rejects incomplete evidence', () {
      expect(
        () => reservation(evidence: inventory(omitLast: true)),
        throwsArgumentError,
      );
    });

    test('rejects unknown or positive evidence', () {
      expect(
        () => reservation(
          evidence: inventory(status: POSOutboxBootstrapEvidenceStatus.unknown),
        ),
        throwsArgumentError,
      );
      expect(
        () => reservation(
          evidence: inventory(status: POSOutboxBootstrapEvidenceStatus.present),
        ),
        throwsArgumentError,
      );
    });

    test('rejects non-atomic inspection', () {
      expect(
        () => reservation(evidence: inventory(atomic: false)),
        throwsArgumentError,
      );
    });

    test('authorization must match exact scope, store and intent', () {
      expect(
        () => reservation(
          evidence: inventory(),
          authorizationScope: POSOutboxBootstrapScope(
            tenantId: 'other-tenant',
            storeId: 'store-1',
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => reservation(
          evidence: inventory(),
          authorizationStoreUuid: 'other-uuid',
        ),
        throwsArgumentError,
      );
      expect(
        () => reservation(
          evidence: inventory(),
          authorizationIntentId: 'other-intent',
        ),
        throwsArgumentError,
      );
    });

    test('journal must be in reservedNew state', () {
      expect(
        () => reservation(
          evidence: inventory(),
          state: POSOutboxBootstrapState.existing,
        ),
        throwsArgumentError,
      );
    });
  });
}

class _TestAuthorization implements POSOutboxNewStoreAuthorization {
  const _TestAuthorization(this.scope, this.storeUuid, this.intentId);

  @override
  final POSOutboxBootstrapScope scope;

  @override
  final String storeUuid;

  @override
  final String intentId;

  @override
  Future<bool> consume({
    required POSOutboxBootstrapScope scope,
    required String storeUuid,
    required String intentId,
  }) async =>
      this.scope == scope &&
      this.storeUuid == storeUuid &&
      this.intentId == intentId;
}
