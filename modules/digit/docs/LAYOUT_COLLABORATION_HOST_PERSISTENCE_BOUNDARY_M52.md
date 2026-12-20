# Layout collaboration host persistence boundary audit (M52)

**Status:** architecture decision and integration gate; no production persistence adapter is introduced.

## Decision

Keep `alhambra_layout_collaboration` transport-neutral and persistence-free.
Do not implement a generic adapter over `Database`, `ResourceTransactionManager`,
POS outbox storage, or the layout asset-library snapshot model. None of those
currently supplies the complete atomic aggregate required by fenced
collaborative publication.

The first concrete adapter must live in the actual application host that owns
the layout document lifecycle and its trusted tenant/workspace identity. That
host must compose its existing database transaction, asset repository,
authorization and event/outbox owner. If no such host has been selected and
traced, implementation is blocked rather than guessed.

## Repository audit

| Existing capability | What it actually provides | Why it is not the collaboration adapter |
|---|---|---|
| `alhambra_layout_core` | Canonical document, asset-reference and metadata value models/codecs | No persistence, identity, transaction or authorization |
| `alhambra_layout_asset_library` | Immutable in-memory catalog/snapshot models, collection pins, reference index and GC proposals | Models and planners only; no repository or durable transaction |
| `alhambra_layout_collaboration` | Presence, leases, sequence/replay, fenced-publication ports and conformance fixtures | Explicitly a host port; no transport or storage |
| `Database` in `alhambra_data` | Generic query/execute and callback transaction API | The included `InMemoryDatabase` records statements and invokes the callback; it does not model rollback, isolation, row locks or durable commit |
| `ResourceTransactionManager` | One-URI resource operations with expected-version conflict result | Not a multi-record transaction for lease + immutable asset + revision + idempotency + outbox |
| `DefaultResourceTransactionManager` | In-memory optimistic version check and resource mutation | Process-local map; timestamp-derived versions; not durable or cross-process atomic |
| POS outbox packages | POS-specific outbox snapshot/codec and Sembast adapter | Different domain and lifecycle; must not become layout collaboration storage |
| Plugin composition transaction engine | Plugin resource/composition lifecycle transactions | Plugin installation/activation is not a layout publication aggregate |

The asset-library types validate a useful domain snapshot but do not persist it.
The layout collaboration gateway is consumed as a host-owned contract; no
production layout-collaboration host adapter was identified in this audit.
Do not infer that an existing POS or plugin host owns restaurant/floor-plan
layout publication merely because it contains layout-related UI.

## Required ownership map before implementation

The host-selection PR must identify exact current paths, consumers and owners
for every row below. One canonical owner is required for each record.

| Record / responsibility | Required owner |
|---|---|
| Layout document and current host revision | Application/domain host that owns the editable layout |
| Immutable asset version and binary metadata | Existing authorized asset repository; binary storage remains behind its asset port |
| Lease owner, expiry and monotonic fencing token | Same transactional persistence boundary as publication enforcement |
| Idempotency command identity and original result | Durable host persistence, scoped by tenant + document + key |
| Per-document event sequence and replay retention | Host event/outbox owner |
| Tenant/workspace identity and authorization | Trusted host identity/policy layer, never client-supplied fields |
| Presence transport and ephemeral state | Host-selected realtime adapter; may be separate from durable publication storage |

Before coding, trace the concrete host's current save path, asset lifecycle,
tenant resolution, transaction implementation, event/outbox publisher,
migration mechanism, offline behavior and test harness. Record which existing
owners can be reused and the exact missing atomic capability.

## Minimum transaction boundary

A new publication command must execute as one authoritative transaction (or
an explicitly equivalent atomic protocol) that:

1. Resolves authenticated actor and authorizes tenant/workspace/document scope.
2. Looks up the idempotency key within that authorized scope. An exact full
   command-identity match returns the original durable result; any mismatch
   returns `idempotencyKeyConflict`.
3. For a new key, verifies current lease owner, session and fencing token using
   the authoritative host clock and transactional state.
4. Compares expected document revision and current immutable asset version.
5. Writes the next immutable asset version and advances the document revision.
6. Allocates the next stable per-document event sequence.
7. Persists the idempotency record, publication result and outbox/event record
   in the same atomic boundary.

A lease read followed by a separate write is forbidden. A broker publish is
not part of the database transaction: commit a durable outbox record first,
then relay at least once with stable event identity and consumer deduplication.
If the host cannot atomically store the asset metadata, revision, idempotency
record and outbox entry, document the alternative protocol and prove its
failure/recovery behavior before adopting it.

## Host adapter acceptance suite

Bind the existing M48 replay/live, M49 lease and M50/M51 fenced-publication
conformance suites to the production persistence adapter. Add adapter-level
tests for:

- Transaction rollback after each write stage, including failure after asset
  write but before outbox/idempotency completion.
- Two independent database connections racing to acquire the same lease.
- Two independent processes racing publication from the same expected
  revision; exactly one commit and one outbox event.
- Stale fencing token after lease expiry and successor acquisition.
- Exact retry after process restart and after lease expiry/revision advance.
- Same key with altered actor, tenant, document, asset version, revision,
  target version, source revision, changed-part set or digest.
- Tenant/workspace/document isolation on reads, lease operations, replay and
  publication.
- Snapshot/checkpoint and replay/high-watermark consistency under concurrent
  commits.
- Outbox relay crash before send, after send but before acknowledgement, and
  duplicate delivery; stable event identity must survive retries.
- Migration/backup/restore and recovery of pending outbox/idempotency records.

Use deterministic barriers at the database/adapter boundary. Do not use sleeps
or in-process mutexes as evidence of database isolation. Run the suite against
the real supported database engine, not only in-memory fakes.

## Explicit non-goals

- No new database abstraction or persistence package.
- No direct dependency from the neutral collaboration package on Sembast,
  SQLite, PostgreSQL, Firebase, WebSocket or a broker.
- No reuse of POS outbox entities or storage keys.
- No document patch replication, automatic conflict merge or silent rebase.
- No claim of durable fencing until the real adapter passes its transaction
  and multi-connection tests.

## Exit criteria

M53 may implement the first adapter only after the host owner is named and its
real persistence/identity/event paths are traced. The implementation PR must
include a reuse-and-ownership matrix, schema/migration plan, failure model,
real-database integration tests and exact CI results.
