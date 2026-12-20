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

      final conflictingRequest = LayoutFencedPublicationRequest(
        documentId: firstRequest.documentId,
        lease: firstRequest.lease,
        expectedAsset: firstRequest.expectedAsset,
        expectedRevision: firstRequest.expectedRevision,
        publishedAsset: firstRequest.publishedAsset,
        sourceRevision: firstRequest.sourceRevision,
        idempotencyKey: firstRequest.idempotencyKey,
        contentDigest: 'sha256:different',
        changedPartIds: firstRequest.changedPartIds,
      );
      final beforeAsset = await fixture.readCurrentAsset();
      final beforeRevision = await fixture.readCurrentRevision();
      final beforeEvents = await fixture.readPublishedEventCount();

      final result = await fixture.gateway.publishFenced(conflictingRequest);

      expect(result.status, LayoutFencedPublicationStatus.idempotencyKeyConflict);
      expectSameAsset(await fixture.readCurrentAsset(), beforeAsset);
      expect(await fixture.readCurrentRevision(), beforeRevision);
      expect(await fixture.readPublishedEventCount(), beforeEvents);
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
      final secondRequest = LayoutFencedPublicationRequest(
        documentId: firstRequest.documentId,
        lease: firstRequest.lease,
        expectedAsset: firstRequest.expectedAsset,
        expectedRevision: firstRequest.expectedRevision,
        publishedAsset: firstRequest.publishedAsset,
        sourceRevision: firstRequest.sourceRevision,
        idempotencyKey: 'concurrent-b',
        contentDigest: 'sha256:concurrent-b',
        changedPartIds: firstRequest.changedPartIds,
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
