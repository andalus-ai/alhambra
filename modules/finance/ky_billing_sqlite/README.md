# ky_billing_sqlite

Optional SQLite schema, migration and invoice-issue support for Billing. It reuses the host's
already-open alhambra_data.Database; it does not own a SQLite connection,
database lifecycle, encryption, backup or recovery.

## Usage

```dart
import 'package:alhambra_data_sqlite/alhambra_data_sqlite.dart';
import 'package:ky_billing_sqlite/ky_billing_sqlite.dart';

final database = Sqlite3Database('host-owned.db');
await database.open();
try {
  await const BillingSqliteMigrator().migrate(database);
  // Compose separately authorized Billing application services here.
} finally {
  await database.close();
}
```

The host owns database lifecycle. Production hosts should open the database
once, inject it into capabilities, and close it only at host shutdown.

## Schema v4

- billing_schema: Billing-owned migration marker; never uses SQLite
  user_version or mutates Accounting's schema marker.
- billing_drafts: mutable, revisioned draft payloads, scoped by tenant and
  legal entity.
- billing_invoices: invoice identity and lifecycle/numbering metadata.
- billing_invoice_snapshots: versioned immutable issued-document payloads
  and content fingerprints.
- billing_numbering_counters: scoped series/period counters.
- billing_issue_idempotency: unique scoped source/request identity,
  fingerprint algorithm and fingerprint (schema v2).
- billing_audit: append-only invoice audit evidence.
- billing_outbox: events committed in the same host transaction as invoice
  state.

Every authoritative key repeats tenant and legal entity. Composite foreign
keys prevent cross-scope invoice references when SQLite foreign keys are
enabled by the host database implementation. Snapshot rows reject updates and
deletes. A new correction must be represented as a new business record/version.

## Important limits

`BillingSqliteInvoiceIssuer` implements the issue transaction against the
host-injected Database. The host must provide actor authorization, scope-aware invoice
number formatting and a clock. It atomically reserves the scoped sequence,
constructs and persists the immutable snapshot, records idempotency, audit and
outbox state, and returns only after commit. Identical retries replay the
original snapshot; a changed fingerprint conflicts. The adapter does not
calculate tax, dispatch outbox events, settle AR, post GL, or convert legacy
double-based DTOs.

The migrator requires an already-open database and runs schema creation and
version-marker updates in one Database.transaction. Version 2 adds explicit
fingerprint-algorithm metadata; old v1 rows are marked `legacy-unspecified`
and are not silently treated as equivalent to a new fingerprint algorithm. It rejects newer or
unknown migration versions. Authorization is performed immediately before
the database transaction so host authorization services may use persistence
without re-entering the same serialized connection. SQLite remains an embedded/single-host option;
multi-host services need a separate relational adapter with equivalent
locking and uniqueness guarantees.


## Invoice draft store (M19)

`BillingSqliteInvoiceDraftStore` implements the application
`BillingInvoiceDraftStore` over the existing schema-v2 `billing_drafts`
table. It scopes every lookup/insert by tenant and legal entity, writes inside
the host database transaction, returns the persisted revision on an identical
retry, and raises a typed conflict when a draft ID is reused with changed
payload. It does not add a table or edit existing drafts.


## M20 invoice draft revision control

The SQLite draft store now supports scoped compare-and-swap revisions and stores complete immutable revision snapshots in schema v3. Existing schema-v2 drafts are backfilled as revision 1. Draft edits preserve the original billable-source snapshot and require trusted host authorization; stale expected revisions fail closed. This remains a draft-only operation and does not issue invoices or trigger accounting effects. See [Billing M20 invoice draft revision control](../../../Docs/capabilities/finance/BILLING_INVOICE_DRAFT_REVISION_CONTROL_M20.md).


## M22 SQLite draft approval lifecycle

Schema v4 adds `billing_draft_approval_state` and
`billing_draft_approval_events`. Existing v3 drafts are backfilled as
revision-bound `draft` state. Approval events have a scoped unique event ID,
actor, exact draft revision, from/to states, timestamp and optional reason.
SQLite triggers reject event updates and deletes.

`BillingSqliteDraftApprovalStore` implements the application transition port.
It checks trusted actor/scope consistency, exact current draft revision and
expected approval status, then appends the event and updates the state in one
host transaction. Identical event retries replay; event-ID reuse with changed
content, stale transitions and stale draft revisions fail closed. Draft
revision writes advance the approval head back to `draft` while retaining
prior revision events, so a prior approval never silently approves edited
content.

The host still owns role evaluation, separation-of-duties policy, authorization,
database lifecycle and transaction configuration. SQLite is a local adapter;
a multi-host deployment needs a server database adapter with equivalent
atomicity and uniqueness guarantees. See [M21 approval lifecycle](../../../Docs/capabilities/finance/BILLING_INVOICE_DRAFT_APPROVAL_M21.md).

 
## M23 approval reads and pending workflows

`BillingSqliteDraftApprovalReader` implements the read-only application port
for current approval state, chronological immutable history and a pending
submission inbox. Queries are scoped by tenant and legal entity. The inbox
uses deterministic keyset pagination and returns only draft ID, revision and
submission time; it does not return invoice/customer payloads. The host must
perform separate read authorization through
`BillingDraftApprovalQueryService`. No schema migration is required (schema
v4). See [M23 approval read workflows](../../../Docs/capabilities/finance/BILLING_APPROVAL_READ_WORKFLOWS_M23.md).
