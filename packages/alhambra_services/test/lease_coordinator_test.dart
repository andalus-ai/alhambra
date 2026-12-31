import 'dart:async';

import 'package:alhambra_services/alhambra_services.dart';
import 'package:test/test.dart';

void main() {
  group('LeaseCoordinator', () {
    test('serializes two owners of one scope and allows progress after release', () async {
      final store = _MemoryLeaseStore();
      final first = LeaseCoordinator(
        store: store,
        ownerId: 'worker-a',
        leaseDuration: const Duration(seconds: 2),
        renewalInterval: const Duration(milliseconds: 200),
        acquireTimeout: const Duration(seconds: 2),
        acquireRetryInterval: const Duration(milliseconds: 5),
      );
      final second = LeaseCoordinator(
        store: store,
        ownerId: 'worker-b',
        leaseDuration: const Duration(seconds: 2),
        renewalInterval: const Duration(milliseconds: 200),
        acquireTimeout: const Duration(seconds: 2),
        acquireRetryInterval: const Duration(milliseconds: 5),
      );
      final entered = Completer<void>();
      final release = Completer<void>();
      var active = 0;
      var maxActive = 0;

      final firstRun = first.runExclusive<void>(
        scopeKey: 'tenant-a/kitchen',
        action: (_) async {
          active++;
          if (active > maxActive) maxActive = active;
          entered.complete();
          await release.future;
          active--;
        },
      );
      await entered.future;
      final secondRun = second.runExclusive<void>(
        scopeKey: 'tenant-a/kitchen',
        action: (_) async {
          active++;
          if (active > maxActive) maxActive = active;
          active--;
        },
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(active, 1);
      release.complete();
      await Future.wait([firstRun, secondRun]);
      expect(maxActive, 1);
    });

    test('renews a long-running action and releases its exact lease', () async {
      final store = _MemoryLeaseStore();
      final coordinator = LeaseCoordinator(
        store: store,
        ownerId: 'worker-a',
        leaseDuration: const Duration(milliseconds: 90),
        renewalInterval: const Duration(milliseconds: 20),
        acquireTimeout: Duration.zero,
      );

      final fence = await coordinator.runExclusive<LeaseFence>(
        scopeKey: 'scope-a',
        action: (fence) async {
          await Future<void>.delayed(const Duration(milliseconds: 130));
          return fence;
        },
      );

      expect(store.renewals, greaterThanOrEqualTo(1));
      expect(store.current('scope-a'), isNull);
      expect(fence.fencingToken, 1);
    });

    test('expired owner cannot renew or release a successor lease', () async {
      final store = _MemoryLeaseStore();
      final first = await store.tryAcquire(
        scopeKey: 'scope-a',
        ownerId: 'worker-a',
        leaseDuration: const Duration(milliseconds: 20),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      final second = await store.tryAcquire(
        scopeKey: 'scope-a',
        ownerId: 'worker-b',
        leaseDuration: const Duration(seconds: 1),
      );

      expect(first, isNotNull);
      expect(second, isNotNull);
      expect(second!.fence.fencingToken, greaterThan(first!.fence.fencingToken));
      expect(await store.renew(fence: first.fence, leaseDuration: const Duration(seconds: 1)), isNull);
      expect(await store.release(fence: first.fence), isFalse);
      expect(store.current('scope-a')!.fence, second.fence);
    });

    test('fails closed when the lease is lost during the protected action', () async {
      final store = _MemoryLeaseStore()..failRenewals = true;
      final coordinator = LeaseCoordinator(
        store: store,
        ownerId: 'worker-a',
        leaseDuration: const Duration(seconds: 1),
        renewalInterval: const Duration(milliseconds: 10),
        acquireTimeout: Duration.zero,
      );

      await expectLater(
        coordinator.runExclusive<void>(
          scopeKey: 'scope-a',
          action: (_) => Future<void>.delayed(const Duration(milliseconds: 30)),
        ),
        throwsA(isA<LeaseLostException>()),
      );
    });


    test('acquisition timeout does not invoke the protected action', () async {
      final store = _MemoryLeaseStore();
      final held = await store.tryAcquire(
        scopeKey: 'scope-a',
        ownerId: 'worker-held',
        leaseDuration: const Duration(seconds: 1),
      );
      var invoked = false;
      final coordinator = LeaseCoordinator(
        store: store,
        ownerId: 'worker-waiting',
        leaseDuration: const Duration(seconds: 1),
        renewalInterval: const Duration(milliseconds: 100),
        acquireTimeout: const Duration(milliseconds: 15),
        acquireRetryInterval: const Duration(milliseconds: 5),
      );

      await expectLater(
        coordinator.runExclusive<void>(
          scopeKey: 'scope-a',
          action: (_) async { invoked = true; },
        ),
        throwsA(isA<LeaseUnavailableException>()),
      );
      expect(invoked, isFalse);
      expect(await store.release(fence: held!.fence), isTrue);
    });

    test('rejects invalid scopes and lease timing', () async {
      final store = _MemoryLeaseStore();
      expect(
        () => LeaseCoordinator(store: store, ownerId: 'worker-a',
          leaseDuration: const Duration(seconds: 1),
          renewalInterval: const Duration(seconds: 1)),
        throwsArgumentError,
      );
      final coordinator = LeaseCoordinator(store: store, ownerId: 'worker-a');
      await expectLater(
        coordinator.runExclusive<void>(scopeKey: ' scope ', action: (_) async {}),
        throwsArgumentError,
      );
    });
  });
}

/// Test-only lease store. A real adapter must persist the monotonic sequence
/// and perform all comparisons/updates atomically on the backend.
class _MemoryLeaseStore implements LeaseStorePort {
  final Map<String, LeaseGrant> _leases = {};
  final Map<String, int> _fences = {};
  int renewals = 0;
  bool failRenewals = false;

  LeaseGrant? current(String scopeKey) {
    final grant = _leases[scopeKey];
    if (grant == null || !grant.expiresAt.isAfter(DateTime.now())) return null;
    return grant;
  }

  @override
  Future<LeaseGrant?> tryAcquire({required String scopeKey, required String ownerId, required Duration leaseDuration}) async {
    final currentGrant = current(scopeKey);
    if (currentGrant != null) return null;
    final token = (_fences[scopeKey] ?? 0) + 1;
    _fences[scopeKey] = token;
    final grant = LeaseGrant(
      fence: LeaseFence(scopeKey: scopeKey, ownerId: ownerId, leaseId: '$ownerId-$token', fencingToken: token),
      expiresAt: DateTime.now().add(leaseDuration),
    );
    _leases[scopeKey] = grant;
    return grant;
  }

  @override
  Future<LeaseGrant?> renew({required LeaseFence fence, required Duration leaseDuration}) async {
    if (failRenewals) throw StateError('simulated backend renewal failure');
    final grant = current(fence.scopeKey);
    if (grant == null || grant.fence != fence) return null;
    renewals++;
    final renewed = LeaseGrant(fence: fence, expiresAt: DateTime.now().add(leaseDuration));
    _leases[fence.scopeKey] = renewed;
    return renewed;
  }

  @override
  Future<bool> release({required LeaseFence fence}) async {
    final grant = current(fence.scopeKey);
    if (grant == null || grant.fence != fence) return false;
    _leases.remove(fence.scopeKey);
    return true;
  }
}
