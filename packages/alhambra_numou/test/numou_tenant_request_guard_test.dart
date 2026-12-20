import 'dart:async';

import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouTenantRequestGuard', () {
    late _Store store;
    late NumouTenantContextManager manager;
    late NumouTenantRequestGuard guard;

    setUp(() async {
      store = _Store();
      manager = NumouTenantContextManager(store: store);
      guard = NumouTenantRequestGuard(contextManager: manager);
      await _activate(manager, 'tenant-a', 'token-a');
    });

    test('returns result while the captured tenant generation is current',
        () async {
      final lease = await manager.captureRequestLease();
      expect(lease, isNotNull);

      final result = await guard.run(
        lease: lease!,
        operation: () async => 'tenant-a-data',
      );

      expect(result, 'tenant-a-data');
    });

    test('rejects a late result after tenant switch', () async {
      final lease = (await manager.captureRequestLease())!;
      final response = Completer<String>();
      var dispatched = false;

      final pending = guard.run(
        lease: lease,
        operation: () {
          dispatched = true;
          return response.future;
        },
      );
      await Future<void>.delayed(Duration.zero);
      expect(dispatched, isTrue);

      await _activate(manager, 'tenant-b', 'token-b');
      response.complete('stale-tenant-a-data');

      await expectLater(
        pending,
        throwsA(isA<NumouStaleTenantRequestException>()),
      );
    });

    test('rejects a late result after sign-out', () async {
      final lease = (await manager.captureRequestLease())!;
      final response = Completer<String>();
      final pending = guard.run(
        lease: lease,
        operation: () => response.future,
      );
      await Future<void>.delayed(Duration.zero);

      await manager.clear();
      response.complete('private-data');

      await expectLater(
        pending,
        throwsA(isA<NumouStaleTenantRequestException>()),
      );
    });

    test('does not dispatch when lease was already invalidated', () async {
      final lease = (await manager.captureRequestLease())!;
      await manager.clear();
      var dispatched = false;

      await expectLater(
        guard.run(
          lease: lease,
          operation: () async {
            dispatched = true;
            return 'must-not-run';
          },
        ),
        throwsA(isA<NumouStaleTenantRequestException>()),
      );
      expect(dispatched, isFalse);
    });


    test('runCurrent captures the lease and returns current tenant result',
        () async {
      var observedTenant = '';
      final result = await guard.runCurrent(
        operation: (lease) async {
          observedTenant = lease.tenantId;
          return 'data:${lease.tenantId}';
        },
      );

      expect(observedTenant, 'tenant-a');
      expect(result, 'data:tenant-a');
    });

    test('runCurrent rejects when there is no active tenant credential',
        () async {
      await manager.clear();

      await expectLater(
        guard.runCurrent(operation: (_) async => 'must-not-run'),
        throwsA(isA<NumouTenantContextUnavailableException>()),
      );
    });

    test('runCurrent rejects a result made stale by a tenant switch',
        () async {
      final response = Completer<String>();
      final pending = guard.runCurrent(
        operation: (_) => response.future,
      );
      await Future<void>.delayed(Duration.zero);

      await _activate(manager, 'tenant-b', 'token-b');
      response.complete('tenant-a-data');

      await expectLater(
        pending,
        throwsA(isA<NumouStaleTenantRequestException>()),
      );
    });

    test('cannot capture a lease without active credentials', () async {
      await manager.clear();
      expect(await manager.captureRequestLease(), isNull);
    });
  });
}

Future<void> _activate(
  NumouTenantContextManager manager,
  String tenantId,
  String token,
) async {
  final revision = await manager.beginSwitch();
  await manager.activate(
    switchRevision: revision,
    context: NumouTenantContext(
      tenantId: tenantId,
      activatedAt: DateTime.now(),
    ),
    tenantBoundTokens: NumouTokenSet(
      accessToken: token,
      expiresAt: DateTime.now().add(const Duration(hours: 1)),
    ),
  );
}

final class _Store implements NumouTenantContextStore {
  NumouTenantContext? context;
  NumouTokenSet? tokens;

  @override
  Future<NumouTenantContext?> readContext() async => context;

  @override
  Future<NumouTokenSet?> read() async => tokens;

  @override
  Future<void> write(NumouTokenSet value) async => tokens = value;

  @override
  Future<bool> writeIfCurrent({
    required String expectedAccessToken,
    required NumouTokenSet tokens,
  }) async {
    if (this.tokens?.accessToken != expectedAccessToken) return false;
    this.tokens = tokens;
    return true;
  }

  @override
  Future<void> activate({
    required NumouTenantContext context,
    required NumouTokenSet tokens,
  }) async {
    this.context = context;
    this.tokens = tokens;
  }

  @override
  Future<void> clear() async {
    context = null;
    tokens = null;
  }
}
