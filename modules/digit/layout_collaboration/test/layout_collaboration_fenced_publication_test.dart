import 'package:alhambra_layout_collaboration/layout_collaboration.dart';
import 'package:test/test.dart';

void main() {
  final current = LayoutMetadataAssetReference(assetId: 'floor', version: 4);
  final next = LayoutMetadataAssetReference(assetId: 'floor', version: 5);
  final lease = LayoutEditLease(
    asset: current,
    ownerParticipantId: 'participant',
    ownerSessionId: 'session',
    fencingToken: 12,
    expiresAt: DateTime.utc(2026, 12, 20, 12),
  );

  LayoutFencedPublicationRequest request({
    String key = 'publish-1',
    String digest = 'sha256:content-a',
    LayoutMetadataAssetReference? expectedAsset,
    LayoutMetadataAssetReference? publishedAsset,
    LayoutEditLease? currentLease,
    int revision = 8,
  }) => LayoutFencedPublicationRequest(
    documentId: 'document-1',
    lease: currentLease ?? lease,
    expectedAsset: expectedAsset ?? current,
    expectedRevision: revision,
    publishedAsset: publishedAsset ?? next,
    sourceRevision: 9,
    idempotencyKey: key,
    contentDigest: digest,
    changedPartIds: const ['wall-1', 'door-2'],
  );

  test('validates exact asset lineage and a nonblank idempotency identity', () {
    expect(request().validated(), isA<LayoutFencedPublicationRequest>());
    expect(
      () => request(publishedAsset: LayoutMetadataAssetReference(assetId: 'floor', version: 6)).validated(),
      throwsArgumentError,
    );
    expect(
      () => request(expectedAsset: LayoutMetadataAssetReference(assetId: 'other', version: 4)).validated(),
      throwsArgumentError,
    );
    expect(() => request(key: ' ').validated(), throwsArgumentError);
    expect(() => request(digest: ' ').validated(), throwsArgumentError);
  });

  test('requires a lease for the exact expected asset version', () {
    final staleLease = LayoutEditLease(
      asset: LayoutMetadataAssetReference(assetId: 'floor', version: 3),
      ownerParticipantId: 'participant',
      ownerSessionId: 'session',
      fencingToken: 11,
      expiresAt: DateTime.utc(2026, 12, 20, 12),
    );
    expect(() => request(currentLease: staleLease).validated(), throwsArgumentError);
  });

  test('successful outcomes identify the immutable committed version', () {
    expect(
      () => const LayoutFencedPublicationResult(
        status: LayoutFencedPublicationStatus.published,
      ).validated(),
      throwsArgumentError,
    );
    expect(
      LayoutFencedPublicationResult(
        status: LayoutFencedPublicationStatus.alreadyPublished,
        publishedAsset: next,
      ).validated().status,
      LayoutFencedPublicationStatus.alreadyPublished,
    );
  });

  test('revision conflicts require current authoritative state', () {
    expect(
      () => const LayoutFencedPublicationResult(
        status: LayoutFencedPublicationStatus.revisionConflict,
      ).validated(),
      throwsArgumentError,
    );
    expect(
      LayoutFencedPublicationResult(
        status: LayoutFencedPublicationStatus.revisionConflict,
        currentAsset: current,
        currentRevision: 10,
      ).validated().currentRevision,
      10,
    );
  });

  test('rejected outcomes cannot claim a committed asset', () {
    expect(
      () => LayoutFencedPublicationResult(
        status: LayoutFencedPublicationStatus.leaseRejected,
        publishedAsset: next,
      ).validated(),
      throwsArgumentError,
    );
  });
}
