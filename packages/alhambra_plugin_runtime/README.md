# Alhambra Plugin Runtime

Host-side runtime for registering, composing, reconciling, and observing plugin
contributions. This package depends on the framework-neutral
`alhambra_plugin_api` contracts and does not depend on a product UI.

## Focused runtime entrypoint

Hosts that only need compiled plugin activation and contribution registration
should import `package:alhambra_plugin_runtime/alhambra_plugin_runtime_core.dart`.
It exports `ExtensionRuntime` and `PluginManager` without eagerly importing
optional installation, recovery, and revocation subsystems. This keeps the
basic plugin activation dependency narrow; hosts that need additional runtime
features can import their focused libraries explicitly.

## Command ownership

`CommandRegistry.ownerOf(commandId)` exposes the current owner for host-side
contribution validation. The host can use it to reject a navigation entry
that attempts to dispatch a command registered by another plugin. Ownership
is runtime bookkeeping, not authorization: the command implementation and
its backend must still validate tenant, workspace, principal and permission
context before applying protected operations.

## Composition lifecycle observability

`DefaultCompositionRuntime` implements
`CompositionLifecycleObservability`. It retains a bounded event history,
provides correlation and owner projections, and offers bounded asynchronous
event subscriptions.

```dart
final runtime = DefaultCompositionRuntime(
  maxLifecycleEvents: 2000,
  maxLifecycleEventSubscribers: 32,
  maxPendingLifecycleEventsPerSubscriber: 256,
);

final subscription = runtime.subscribeLifecycleEvents((event) {
  // Keep observers fast. Delivery is asynchronous and isolated from lifecycle
  // callbacks, but callback work should still be handed off to a worker.
  print('${event.correlationId}: ${event.operation.name} ${event.status.name}');
});

final transaction = runtime.beginTransaction(
  correlationId: 'install-editor',
  lifecycle: editorLifecycle,
)..stage(CommandNode(commandId: 'save', ownerId: 'editor'));

transaction.commit();

final timeline = runtime.timelineForCorrelation('install-editor');
final owner = runtime.ownerLifecycleSummary('editor');
final recentFailures = runtime.queryLifecycleEvents(
  status: CompositionLifecycleStatus.failed,
  limit: 50,
);

subscription.cancel();
```

### Delivery and backpressure

- Lifecycle events are added to in-memory history synchronously.
- Subscriber callbacks run in microtasks, never inline in a composition callback.
- Each subscriber has its own bounded pending queue. The default capacity is
  128 events; the newest event is dropped for that subscriber when full.
- The default subscriber limit is 64. Exceeding it throws `StateError` rather
  than silently creating unbounded fan-out.
- `droppedLifecycleEventCount` reports aggregate subscriber drops;
  `subscription.droppedEventCount` reports drops for one subscriber.
- Listener exceptions are isolated. They do not change composition results.
- Cancellation removes the subscriber and clears its queued events.
- The event history defaults to 1,000 events and is a rolling in-memory window.
  Query and timeline results are therefore limited to retained history.

### Queries and projections

`queryLifecycleEvents` supports correlation ID, owner ID, operation, status,
inclusive `from`/`to` bounds, exclusive `before` pagination, and a result
limit. Results retain event order (oldest first). `timelineForCorrelation`
is a convenience projection. Owner summaries include current runtime state,
retained event/failure counts, last event time, and last retained failure.

The observability contracts live in `alhambra_plugin_api`; implementations
can be replaced without coupling consumers to JSONL, a database, or a telemetry
vendor. The JSONL lifecycle runtime facade also exposes the runtime's
subscription and in-memory query methods, while its `query()` method reads
durable history after flushing accepted journal events.

## Packages

- `alhambra_plugin_api`: stable plugin and observability contracts.
- `alhambra_plugin_runtime`: in-memory composition runtime and observability.
- `alhambra_lifecycle_file_store`: optional durable JSONL adapter.
- `alhambra_plugin_install_sqlite`: optional SQLite-backed plugin installation journal with append-only transition history and atomic recovery claims.

## Plugin package integrity and trust

The default `DefaultPluginPackageVerifier` fails closed unless a host injects
a `PluginPayloadIntegrityVerifier`. Signed packages also require a
`PluginCryptographicSignatureVerifier`. These interfaces deliberately do not
bundle cryptographic primitives; select a vetted implementation in the host.

```dart
final runtime = ExtensionRuntime(
  pluginPayloadIntegrityVerifier: payloadDigestAdapter,
  pluginSignatureVerifier: signatureAdapter,
);

runtime.pluginTrustStore.addTrustedKey(
  TrustedKey(
    keyId: 'publisher-key',
    algorithm: 'ed25519',
    publicKey: encodedPublicKey,
    publisherId: 'publisher.example',
    notBefore: keyValidFrom,
    notAfter: keyValidUntil,
  ),
);
runtime.pluginTrustStore.addTrustedPublisher('publisher.example');
```

The runtime shares one trust-store instance with its default package verifier.
Unsigned packages can be permitted by policy, but still require payload
integrity verification and remain classified as `unsigned`. A signed package
is `verified` after digest and signature verification; it is `trusted` only
when its publisher is explicitly trusted. See
[Plugin Package Integrity and Trust](../../Docs/PLUGIN_PACKAGE_INTEGRITY_AND_TRUST.md)
for canonical statement and key lifecycle boundaries.

## Transactional package installation

`TransactionalPluginInstaller` verifies a package, runs host preflight,
extracts an archive into an isolated staging area under bounded resource
limits, promotes it reversibly, and persists the installed-plugin record.
It does not load or execute downloaded code or activate plugins.

Hosts must provide `PluginPackageArchive`, `PluginInstallPreflight`,
`PluginInstallFileSystem`, `TransactionalInstalledPluginStore` and a durable
`PluginInstallJournal` adapter. The installed-record adapter must implement
atomic create-if-absent and compare-and-remove semantics. Filesystem
implementations must independently enforce staging-root containment and safe
exclusive writes. The journal and filesystem adapters must support
reconciliation of interrupted operations; in-memory test doubles are not
production durability guarantees.

See [Transactional Plugin Installation](../../Docs/TRANSACTIONAL_PLUGIN_INSTALLATION.md)
for the transaction sequence, archive threat model and recovery limitations.

## Installation recovery and reconciliation

`PluginInstallRecoveryPlanner` compares unresolved journal entries with
read-only filesystem inspection and installed-record metadata. It emits
recommendations only; it never mutates files, metadata or journal state.

`PluginInstallRecoveryExecutor` accepts one finding only after the host
explicitly supplies an operator identity and approval ID. It re-inspects the
filesystem and installed record, rejects stale evidence, atomically claims the
journal entry, and executes one bounded action. The journal adapter must
implement `PluginInstallRecoveryJournal.compareAndSet` durably and atomically,
fencing both expected status and update timestamp. It must enforce unique
approval IDs within the host audit scope and return only the latest unresolved
entry per operation.

Recovery actions are limited to discarding orphan staging, rolling back a
provably operation-owned promotion, finalizing a promotion whose installed
record matches, or closing a pre-install operation with no side effects.
Unknown ownership, mismatched records, incomplete metadata and interrupted
recovery claims require manual review. A recovery claim that loses its outcome
write is deliberately left unresolved; it is not automatically retried.

The filesystem adapter's `inspectOperation` must be read-only and report
operation ownership from trusted adapter metadata, not from path-name
similarity. `finalizePromotion`, `rollbackPromotion` and
`discardStaging` must have documented idempotency behavior. See
[Transactional Plugin Installation](../../Docs/TRANSACTIONAL_PLUGIN_INSTALLATION.md)
for the complete recovery protocol and its limitations.


For a durable SQLite implementation of `PluginInstallRecoveryJournal`, see [`alhambra_plugin_install_sqlite`](../alhambra_plugin_install_sqlite/README.md). The adapter persists a current operation projection and append-only history, but does not provide filesystem atomicity or worker leases.
## Plugin installation worker leases

The transactional installer and recovery executor accept an optional
`PluginInstallOperationLeaseStore`. When configured, both require fenced
journal/filesystem adapters; installation also requires a fenced installed
record store. The runtime registers the monotonic token before side effects and
renews it at operation boundaries and during archive streaming.

`InMemoryPluginInstallOperationLeaseStore` is a single-process reference
implementation only. Production hosts must supply a durable, atomic lease
store and adapters that serialize their token checks with every mutation.
See [Plugin installation worker leases and fencing](../../Docs/PLUGIN_INSTALL_WORKER_LEASES_AND_FENCING.md).


## Authorized revocation access-audit inspection

`PluginRevocationAccessAuditInspectionService` exposes bounded,
scope-filtered reads of the durable plugin-revocation access log. It requires a
dedicated `PluginRevocationAccessAuditAuthorizer`, separate from the
ordinary operations-inspection permission. Each allowed or denied attempt is
appended as an `accessAudit` resource before any read; an audit write
failure or missing read adapter fails closed. The host must derive the
principal from its authenticated session and must not trust caller-supplied
actor or scope identifiers.

The inspection query supports a 1..200 record limit and a half-open time
range. Storage adapters enforce scope/time filtering and ordering. See
[Authorized Plugin Revocation Access-Audit Inspection](../../Docs/AUTHORIZED_REVOCATION_ACCESS_AUDIT_INSPECTION.md)
for the request sequence, host wiring, database permissions, retention, and
integrity limitations.


## Tamper-evident revocation access-audit integrity

SQLite and PostgreSQL revocation audit adapters optionally implement
`PluginRevocationAccessAuditChainStore`. Their append path atomically commits
the audit row, its per-scope SHA-256 chain entry, and the chain head. The
verification result identifies whether the chain is internally consistent
with the audit rows and stored head. Hosts should authorize verification
requests through the dedicated audit-trail permission boundary.

The initial chain-table migration backfills historical rows once; subsequent
migrations do not silently repair existing chain state. A local hash chain
detects edits and unchained inserts but is not immutable against a privileged
database operator who can rewrite all local state. Signed external checkpoints
or immutable archival are required for stronger protection. See
[Revocation Access-Audit Hash Chain](../../Docs/REVOCATION_ACCESS_AUDIT_HASH_CHAIN.md).
