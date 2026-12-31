# Alhambra Services

Pure-Dart, domain-neutral cross-cutting service contracts and orchestration.
No Flutter or product-domain dependency.

## Durable scope leases

The coordination API exposes:

- `LeaseStorePort`: backend-owned atomic acquire, renew and compare-and-release.
- `LeaseFence`: immutable owner generation with a monotonically increasing
  fencing token.
- `LeaseCoordinator`: bounded acquisition, periodic renewal and fail-closed
  completion when ownership is lost.

A real backend adapter must provide linearizable per-scope lease operations,
use an authoritative backend clock, persist a never-reused fencing sequence,
and reject stale fencing tokens atomically with every protected write. The
coordinator does not make un-fenced writes safe and cannot cancel a paused
worker after lease loss.

No production lease-store adapter is included in this package. In-memory
implementations are test-only. Numou remains the default Alhambra service
integration, but a Numou adapter must wait for a reviewed, versioned Numou
lease API contract; this package does not invent REST routes or wire schemas.

See [Durable scope lease coordination M36](../../Docs/architecture/DURABLE_SCOPE_LEASE_COORDINATION_M36.md).
