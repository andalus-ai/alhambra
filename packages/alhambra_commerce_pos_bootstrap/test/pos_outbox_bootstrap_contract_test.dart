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
}
