import 'package:alhambra_layout_collaboration/layout_collaboration.dart';
import 'package:alhambra_layout_core/layout_core.dart';
import 'package:test/test.dart';

/// Adapter-owned fixture backed by the real publication transaction and
/// durable event/outbox path. Each request factory must return a valid request
/// for the current fixture state unless its name says otherwise.
abstract interface class LayoutFencedPublicationConformanceFixture {
  LayoutFencedPublicationGateway get gateway;

  Future<void> reset();
  Future<LayoutFencedPublicationRequest> createValidRequest({
    required String idempotencyKey,
    required String contentDigest,
  });
  Future<void> expireLeaseFor(LayoutFencedPublicationRequest request);
  Future<LayoutFencedPublicationRequest> createStaleLeaseRequest();
  Future<LayoutFencedPublicationRequest> createRevisionConflictRequest();
  Future<LayoutMetadataAssetReference> readCurrentAsset();
  Future<int> readCurrentRevision();
  Future<int> readPublishedEventCount();
  Future<void> dispose();
}

/// Reusable behavioral checks for a real host-side atomic publication adapter.
///
/// The fixture must observe durable state and the actual event/outbox record.
/// Fakes or client-side checks cannot establish transaction atomicity.
void defineLayoutFencedPublicationConformance({
  required Future<LayoutFencedPublicationConformanceFixture> Function()
      createFixture,
}) {
  group('Layout fenced publication conformance', () {
    late LayoutFencedPublicationConformanceFixture fixture;

    setUp(() async {
      fixture = await createFixture();
      await fixture.reset();
    });

    tearDown(() async {
      await fixture.dispose();
    });

    void expectSameAsset(
      LayoutMetadataAssetReference actual,
      LayoutMetadataAssetReference expected,
    ) {
      expect(actual.assetId, expected.assetId);
      expect(actual.version, expected.version);
    }

    test('same idempotency key and digest return one durable publication',
        () async {
      final request = await fixture.createValidRequest(
        idempotencyKey: 'retryable-publish',
        contentDigest: 'sha256:stable-content',
      );

      final first = (await fixture.gateway.publishFenced(request)).validated();
      await fixture.expireLeaseFor(request);
      final second = (await fixture.gateway.publishFenced(request)).validated();

      expect(first.status, LayoutFencedPublicationStatus.published);
      expect(second.status, LayoutFencedPublicationStatus.alreadyPublished);
      expectSameAsset(second.publishedAsset!, first.publishedAsset!);
      expect(await fixture.readPublishedEventCount(), 1);
    });

    test('same idempotency key with a different digest never mutates state',
        () async {
      final firstRequest = await fixture.createValidRequest(
        idempotencyKey: 'reused-key',
        contentDigest: 'sha256:first',
      );
      final first = await fixture.gateway.publishFenced(firstRequest);
      expect(first.status, LayoutFencedPublicationStatus.published);

      final conflictingRequest = _copyRequest(
        firstRequest,
        contentDigest: 'sha256:different',
      );
      final beforeAsset = await fixture.readCurrentAsset();
      final beforeRevision = await fixture.readCurrentRevision();
      final beforeEvents = await fixture.readPublishedEventCount();

      final result = await fixture.gateway.publishFenced(conflictingRequest);

      expect(
        result.status,
        LayoutFencedPublicationStatus.idempotencyKeyConflict,
      );
      expectSameAsset(await fixture.readCurrentAsset(), beforeAsset);
      expect(await fixture.readCurrentRevision(), beforeRevision);
      expect(await fixture.readPublishedEventCount(), beforeEvents);
    });

    test(
        'same key and digest with any other command identity mismatch is a conflict',
        () async {
      final original = await fixture.createValidRequest(
        idempotencyKey: 'complete-command-identity',
        contentDigest: 'sha256:unchanged-content',
      );
      final published = await fixture.gateway.publishFenced(original);
      expect(published.status, LayoutFencedPublicationStatus.published);

      final alternateActorLease = LayoutEditLease(
        asset: original.lease.asset,
        ownerParticipantId: 'different-actor',
        ownerSessionId: original.lease.ownerSessionId,
        fencingToken: original.lease.fencingToken,
        expiresAt: original.lease.expiresAt,
      );
      final variants = <LayoutFencedPublicationRequest>[
        _copyRequest(original, expectedRevision: original.expectedRevision + 1),
        _copyRequest(original, sourceRevision: original.sourceRevision + 1),
        _copyRequest(original, changedPartIds: const ['wall-1']),
        _copyRequest(original, lease: alternateActorLease),
      ];

      for (final conflictingRequest in variants) {
        final beforeAsset = await fixture.readCurrentAsset();
        final beforeRevision = await fixture.readCurrentRevision();
        final beforeEvents = await fixture.readPublishedEventCount();

        final result = await fixture.gateway.publishFenced(conflictingRequest);

        expect(
          result.status,
          LayoutFencedPublicationStatus.idempotencyKeyConflict,
        );
        expectSameAsset(await fixture.readCurrentAsset(), beforeAsset);
        expect(await fixture.readCurrentRevision(), beforeRevision);
        expect(await fixture.readPublishedEventCount(), beforeEvents);
      }
    });

    test('stale fencing token is rejected without changing durable state',
        () async {
      final staleRequest = await fixture.createStaleLeaseRequest();
      final beforeAsset = await fixture.readCurrentAsset();
      final beforeRevision = await fixture.readCurrentRevision();
      final beforeEvents = await fixture.readPublishedEventCount();

      final result = await fixture.gateway.publishFenced(staleRequest);

      expect(result.status, LayoutFencedPublicationStatus.leaseRejected);
      expectSameAsset(await fixture.readCurrentAsset(), beforeAsset);
      expect(await fixture.readCurrentRevision(), beforeRevision);
      expect(await fixture.readPublishedEventCount(), beforeEvents);
    });

    test('stale expected revision returns authoritative conflict state',
        () async {
      final staleRequest = await fixture.createRevisionConflictRequest();

      final result =
          (await fixture.gateway.publishFenced(staleRequest)).validated();
      final actualAsset = await fixture.readCurrentAsset();
      final actualRevision = await fixture.readCurrentRevision();

      expect(result.status, LayoutFencedPublicationStatus.revisionConflict);
      expectSameAsset(result.currentAsset!, actualAsset);
      expect(result.currentRevision, actualRevision);
    });

    test('competing publications from one revision commit at most once',
        () async {
      final firstRequest = await fixture.createValidRequest(
        idempotencyKey: 'concurrent-a',
        contentDigest: 'sha256:concurrent-a',
      );
      final secondRequest = _copyRequest(
        firstRequest,
        idempotencyKey: 'concurrent-b',
        contentDigest: 'sha256:concurrent-b',
      );

      final results = await Future.wait([
        fixture.gateway.publishFenced(firstRequest),
        fixture.gateway.publishFenced(secondRequest),
      ]);
      expect(
        results.where((result) =>
            result.status == LayoutFencedPublicationStatus.published),
        hasLength(1),
      );
      expect(
        results.where((result) =>
            result.status == LayoutFencedPublicationStatus.revisionConflict),
        hasLength(1),
      );
      expect(await fixture.readPublishedEventCount(), 1);
    });
  });
}

LayoutFencedPublicationRequest _copyRequest(
  LayoutFencedPublicationRequest request, {
  String? documentId,
  LayoutEditLease? lease,
  LayoutMetadataAssetReference? expectedAsset,
  int? expectedRevision,
  LayoutMetadataAssetReference? publishedAsset,
  int? sourceRevision,
  String? idempotencyKey,
  String? contentDigest,
  Iterable<String>? changedPartIds,
}) =>
    LayoutFencedPublicationRequest(
      documentId: documentId ?? request.documentId,
      lease: lease ?? request.lease,
      expectedAsset: expectedAsset ?? request.expectedAsset,
      expectedRevision: expectedRevision ?? request.expectedRevision,
      publishedAsset: publishedAsset ?? request.publishedAsset,
      sourceRevision: sourceRevision ?? request.sourceRevision,
      idempotencyKey: idempotencyKey ?? request.idempotencyKey,
      contentDigest: contentDigest ?? request.contentDigest,
      changedPartIds: changedPartIds ?? request.changedPartIds,
    );
