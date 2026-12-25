# Billing SQLite Issue Coordinator — M2-E5

**Status:** First SQLite-backed issue implementation. It is an embedded/single-host adapter, not a multi-host service implementation.

## Runtime composition

The host opens and owns one `alhambra_data.Database`, applies `BillingSqliteMigrator`, and injects that database into `BillingSqliteInvoiceIssuer`. The host also injects:

- `BillingInvoiceIssueAuthorizer`: checks the actor's permission for the trusted tenant/legal-entity scope.
- `BillingInvoiceNumberFormatter`: applies the trusted scope's configured numbering policy to a reserved sequence.
- A clock: supplies the authoritative issue timestamp.

The adapter does not open/close the database, create another storage abstraction, invent invoice-number formatting rules, or own host identity and authorization.

## Atomic issue transaction

The adapter runs the issue operation inside one host `Database.transaction`. The SQLite adapter uses `BEGIN IMMEDIATE`, serializes operations on the connection, and acquires the write reservation before the callback.

1. Authorize the actor immediately before entering the database transaction, before reading a prior idempotent receipt or mutating records. This occurs outside the serialized connection transaction so an authorization service may safely use persistence without re-entering the same connection.
2. Look up the source idempotency tuple under tenant AND legal entity.
3. If it exists, compare fingerprint algorithm, fingerprint and stable invoice ID; return the stored immutable snapshot for an identical retry, otherwise raise a conflict.
4. Reject a colliding invoice ID in the same tenant/legal-entity scope.
5. Insert the numbering counter if absent, read the next sequence, and ask the host formatter for the invoice number.
6. Obtain the transaction issue timestamp and call the side-effect-free snapshot factory.
7. Validate snapshot invoice ID, tenant, legal entity, reserved invoice number and issue timestamp.
8. Increment the counter and persist invoice lifecycle metadata, versioned immutable snapshot, idempotency record, append-only audit and transactional outbox event.
9. Return the receipt only after the transaction commits.

Any exception rolls back counter creation/increment and all issue records. The SQLite implementation's transaction serializes competing writers on its connection; the database uniqueness constraints remain the durable guard. Multi-process/multi-host deployments need a server-grade adapter and must not assume this local SQLite implementation provides distributed locking.

## Fingerprint migration

Schema v2 adds `fingerprint_algorithm` to `billing_issue_idempotency`. Existing v1 rows receive the explicit `legacy-unspecified` marker. Such rows are not silently considered equivalent to a newly declared algorithm; retries using a different algorithm conflict. The caller/source adapter remains responsible for producing a canonical, versioned fingerprint.

## Event and ownership boundaries

- The outbox event is inserted in the same transaction; no dispatcher or delivery guarantee is added. Delivery remains at-least-once and consumers deduplicate by event ID.
- Billing owns invoice document lifecycle, numbering, issue idempotency, audit and outbox.
- Tax supplies tax evidence; Billing freezes it in the snapshot.
- AR owns receivable balances/allocations. Accounting owns GL posting. Payment/host adapters own provider execution.
- Legacy Billing `double` amounts are not converted or used as authoritative inputs.

## Tests added

- Commit writes invoice, snapshot, idempotency, audit and outbox together.
- Same-fingerprint retry replays the original snapshot without consuming a number or duplicating audit/outbox.
- Fingerprint mismatch conflicts without a second number.
- Snapshot-factory failure rolls back the counter and all issue records.
- Tenant/legal-entity scopes isolate identical source identities and numbering.
- Authorization denial causes no mutation.
- Concurrent identical calls yield one issue and one replay.
- Schema v1 migration adds explicit fingerprint-algorithm metadata.

## Remaining production gates

- Run formatting, analyzer and all package/architecture/documentation CI.
- Add multi-process integration tests against the supported host deployment model.
- Define and implement a durable outbox dispatcher with lease/retry/dead-letter policy and consumer deduplication.
- Implement a scoped reader and pagination only after read authorization and exact snapshot hydration are covered.
- Add host-specific authorization, numbering configuration and clock conformance tests.
- Do not claim multi-host support, exactly-once delivery, tax calculation, AR settlement, GL posting, payment execution or legacy conversion.
