import 'package:alhambra_layout_core/layout_core.dart';
import 'package:alhambra_layout_collaboration/layout_collaboration.dart';
import 'package:test/test.dart';

/// Host-owned fixture for lease fencing conformance.
///
/// Implement these barriers and clock controls in the real persistence adapter
/// test harness. They must coordinate actual acquire transactions, not sleeps
/// or a client-side fake around the production gateway.
abstract interface class LayoutCollaborationLeaseConformanceFixture {
  LayoutCollaborationGateway get gateway;
  LayoutMetadataAssetReference get asset;

  Future<void> reset();
  Future<void> setAuthoritativeTime(DateTime utc);
  Future<void> armConcurrentAcquireBarrier();
  Future<void> waitForConcurrentAcquireBarrier();
  Future<void> releaseConcurrentAcquireBarrier();
  Future<void> dispose();
}

/// Defines reusable lease ownership tests for a host collaboration adapter.
///
/// The suite verifies observable gateway behavior. It does not replace
/// database-specific isolation, durability, tenant authorization or the
/// publication-time fencing check; those require adapter-owned integration
/// tests against the actual storage and write path.
void defineLayoutCollaborationLeaseConformance({
  required Future<LayoutCollaborationLeaseConformanceFixture> Function()
      createFixture,
  Duration leaseTtl = const Duration(minutes: 2),
}) {
  if (leaseTtl <= Duration.zero) {
    throw ArgumentError.value(leaseTtl, 'leaseTtl');
  }

  group('Layout collaboration lease conformance', () {
    late LayoutCollaborationLeaseConformanceFixture fixture;
    late DateTime hostTime;

    setUp(() async {
      fixture = await createFixture();
      await fixture.reset();
      hostTime = DateTime.utc(2026, 1, 1);
      await fixture.setAuthoritativeTime(hostTime);
    });

    tearDown(() async {
      await fixture.dispose();
    });

    LayoutEditLeaseRequest request(String participant, String session) =>
        LayoutEditLeaseRequest(
          asset: fixture.asset,
          participantId: participant,
          sessionId: session,
          requestedTtl: leaseTtl,
        ).validated();

    test('concurrent acquisitions have exactly one owner', () async {
      await fixture.armConcurrentAcquireBarrier();
      final firstFuture = fixture.gateway.acquireLease(
        request('participant-a', 'session-a'),
      );
      final secondFuture = fixture.gateway.acquireLease(
        request('participant-b', 'session-b'),
      );

      await fixture.waitForConcurrentAcquireBarrier();
      await fixture.releaseConcurrentAcquireBarrier();

      final results = await Future.wait([firstFuture, secondFuture]);
      expect(results.whereType<LayoutEditLease>(), hasLength(1));

      final winner = results.whereType<LayoutEditLease>().single;
      final current = await fixture.gateway.readLease(fixture.asset);
      expect(current?.fencingToken, winner.fencingToken);
      expect(current?.ownerParticipantId, winner.ownerParticipantId);
      expect(current?.ownerSessionId, winner.ownerSessionId);
    });

    test('fencing token increases after release and stale release is harmless',
        () async {
      final first = await fixture.gateway.acquireLease(
        request('participant-a', 'session-a'),
      );
      expect(first, isNotNull);
      final firstLease = first!;
      await fixture.gateway.releaseLease(firstLease);

      final successor = await fixture.gateway.acquireLease(
        request('participant-b', 'session-b'),
      );
      expect(successor, isNotNull);
      final successorLease = successor!;
      expect(successorLease.fencingToken, greaterThan(firstLease.fencingToken));

      // A delayed duplicate release for the old token must not release the
      // successor's lease.
      await fixture.gateway.releaseLease(firstLease);
      final current = await fixture.gateway.readLease(fixture.asset);
      expect(current?.fencingToken, successorLease.fencingToken);
      expect(current?.ownerSessionId, successorLease.ownerSessionId);
    });

    test('expiry advances fencing and rejects renewal by the stale owner',
        () async {
      final first = await fixture.gateway.acquireLease(
        request('participant-a', 'session-a'),
      );
      expect(first, isNotNull);
      final firstLease = first!;

      hostTime = firstLease.expiresAt.add(const Duration(microseconds: 1));
      await fixture.setAuthoritativeTime(hostTime);

      final successor = await fixture.gateway.acquireLease(
        request('participant-b', 'session-b'),
      );
      expect(successor, isNotNull);
      final successorLease = successor!;
      expect(successorLease.fencingToken, greaterThan(firstLease.fencingToken));

      final staleRenewal = await fixture.gateway.renewLease(
        firstLease,
        requestedTtl: leaseTtl,
      );
      expect(staleRenewal, isNull);

      final current = await fixture.gateway.readLease(fixture.asset);
      expect(current?.fencingToken, successorLease.fencingToken);
      expect(current?.ownerSessionId, successorLease.ownerSessionId);
    });

    test('release is idempotent for the same lease token', () async {
      final lease = await fixture.gateway.acquireLease(
        request('participant-a', 'session-a'),
      );
      expect(lease, isNotNull);

      await fixture.gateway.releaseLease(lease!);
      await fixture.gateway.releaseLease(lease);

      expect(await fixture.gateway.readLease(fixture.asset), isNull);
    });
  });
}
