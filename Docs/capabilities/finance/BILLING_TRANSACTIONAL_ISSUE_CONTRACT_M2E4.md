# Billing Transactional Issue Contract — M2-E4

**Status:** Application contract only. No production issue coordinator or persistence writer is enabled.

## Request identity and replay

An issue request carries a stable source identity tuple (source system, source type, source ID, request version) plus an explicit fingerprint algorithm and content fingerprint. The database uniqueness boundary is tenant + legal entity + that tuple. Repeating the same tuple and fingerprint returns the original receipt without consuming a number; repeating the tuple with a different fingerprint is a conflict. A caller must not increment requestVersion simply to evade a conflict.

The caller allocates a stable invoice ID before the first attempt and reuses it on retries. The source fingerprint must be generated from a canonical, versioned representation by the trusted host/source adapter; this contract does not prescribe an algorithm or silently hash non-canonical maps.

## Numbering and immutable snapshot

The request identifies a numbering series and period. The transaction coordinator reserves the next number inside the same database transaction that persists the invoice. Only after reservation does it call the side-effect-free `BillingInvoiceSnapshotFactory` with the reserved invoice number and transaction issue timestamp.

The factory must be deterministic and must not perform I/O, tax calculation, external calls or authorization. Its resulting snapshot must match the trusted scope and requested invoice ID. The coordinator validates those values before persistence.

## Required authorization and atomic boundary

The host resolves `BillingScope` from authenticated context. The application service invokes `BillingInvoiceIssueAuthorizer`; a scope object is context, not a permission grant. Missing scope, denied permission, or authorization/persistence errors fail closed.

One `Database.transaction` must coordinate, in order appropriate to the adapter:

1. Actor authorization and authoritative tenant/legal-entity scope validation.
2. Idempotency lookup; return the original committed receipt for identical fingerprint, conflict for changed fingerprint.
3. Stable invoice ID collision check.
4. Tenant/legal-entity/series/period number reservation under concurrency-safe uniqueness/locking.
5. Snapshot factory invocation and strict scope/identity validation.
6. Invoice lifecycle row and immutable versioned snapshot insert.
7. Idempotency receipt insert.
8. Append-only audit insert with actor identity.
9. Transactional outbox event insert.
10. Commit, then return the durable receipt.

If any step fails, all writes and number reservation roll back. No success receipt, UI success state or domain event may escape before commit. Outbox delivery is at-least-once; consumers deduplicate by stable event ID.

## Package and ownership boundaries

- `ky_billing_application` defines Flutter-independent ports and immutable request/receipt contracts.
- The persistence adapter uses the host-injected `alhambra_data.Database` / `DatabaseTransaction`; no parallel database manager or connection lifecycle.
- Billing owns invoice document lifecycle, numbering, issue idempotency, audit and its outbox.
- Tax supplies tax determination/evidence; Billing freezes evidence in the snapshot.
- AR owns receivable balances and allocations. Accounting owns GL posting. Payment/host adapters own provider execution.
- SQLite remains an optional embedded/single-host adapter. Multi-host deployments require equivalent server-side transaction, locking and uniqueness guarantees.

## Not implemented in M2-E4

No coordinator, authorization implementation, SQL writer, numbering algorithm, canonical fingerprint generator, dispatcher, read adapter or legacy DTO conversion is added. In particular, legacy `double` amounts are not accepted as authoritative snapshot values. These require a separately tested adapter milestone with rollback, concurrent issue, replay, mismatch, scope-isolation and failure-injection tests.
