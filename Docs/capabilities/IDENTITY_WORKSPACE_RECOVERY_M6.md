# Identity, workspace and recovery ownership M6

**Baseline:** `main` at `87653f84359e85185be25261742e039dea6436ca`  
**Scope:** source-backed ownership and operational boundaries across identity,
authorization, data contracts, secure storage, lifecycle persistence,
revocation and plugin-install recovery.  
**Evidence boundary:** package manifests, public barrels, selected package
READMEs, test entrypoint names and existing security/recovery contracts were
inspected. This is a documentation audit, not a security assessment, test run,
backup drill, or production-readiness certification.

## 1. Capability/package ownership

| Surface | Owns | Does not own / limit |
|---|---|---|
| [alhambra_identity](../../packages/alhambra_identity/README.md) | Pure-Dart user/principal/session, organization/team/membership, role/permission/scope, policy/evaluation and repository/service contracts. | Authentication proof, tenant provisioning, remote IdP integration or persistence engine. |
| [alhambra_identity_sqlite](../../packages/alhambra_identity_sqlite/README.md) | SQLite membership, role and authorization-audit adapters. | User/organization repositories, multi-instance shared authorization, host identity trust or database operations policy. |
| [alhambra_identity_oauth](../../packages/alhambra_identity_oauth/README.md) | OAuth token provider and secure token-store bridge for alhambra_network. | Not the identity-domain repository adapter; does not establish user/tenant authorization. |
| [alhambra_data](../../packages/alhambra_data/README.md) | Pure-Dart storage, cache, connectivity, repository, offline queue, sync/conflict and file contracts. | Concrete durability, encryption/key custody, domain schemas or platform-specific implementation. |
| [alhambra_data_sqlite](../../packages/alhambra_data_sqlite/README.md) | Optional pure-Dart SQLite implementations for shared data contracts. | Android/iOS plugin support, cross-process locks or network-filesystem coordination. |
| [alhambra_data_secure](../../packages/alhambra_data_secure/README.md) | Flutter secure-storage adapter for SecureStore. | Host backup/restore rules, Keychain/Keystore policy, token lifecycle or native verification claims. |
| [alhambra_lifecycle_file_store](../../packages/alhambra_lifecycle_file_store/README.md) | Single-process JSONL composition-lifecycle diagnostics and maintenance audit adapter. | Multi-process writer safety, power-loss durability or general application backup. |
| [alhambra_lifecycle_sqlite_store](../../packages/alhambra_lifecycle_sqlite_store/README.md) | SQLite composition-lifecycle event/maintenance audit adapter. | Automatic backup/VACUUM, host scheduling or cross-store disaster recovery. |
| [alhambra_plugin_revocation_sqlite](../../packages/alhambra_plugin_revocation_sqlite/README.md) | Single-host transactional revocation journal/outbox, replay, scope and audit persistence. | Multi-host coordination; publisher delivery is at-least-once. |
| [alhambra_plugin_revocation_postgres](../../packages/alhambra_plugin_revocation_postgres/README.md) | PostgreSQL transactional revocation journal/outbox and multi-worker claims. | Authentication, scope resolution, approval verification or exactly-once external effects. |
| [alhambra_plugin_install_sqlite](../../packages/alhambra_plugin_install_sqlite/README.md) | Durable SQLite install journal, leases, fencing, installed-plugin records and audit operations. | Atomic transaction across SQLite and filesystem, universal filesystem adapter or automatic recovery. |

The dependency direction is capability/host → neutral contracts → optional
adapter. A domain package must not absorb SQLite/Flutter implementation details;
a storage contract must not absorb identity or plugin-install business rules.
Use the existing contract and adapter rather than creating parallel stores,
registries, lifecycle engines or authorization APIs.

## 2. Identity and authorization trust boundary

The identity package is pure Dart and separates domain contracts from
implementations. The SQLite adapter currently implements membership, role and
authorization-audit persistence. The package README explicitly leaves
authentication and organization provisioning outside this adapter.

Required host sequence:

1. Authenticate the actor using a trusted host boundary.
2. Resolve tenant/workspace ownership from trusted server-side data.
3. Construct the in-process principal and organization context.
4. Evaluate permission against active membership, resolved roles, resource
   scope and deny policies.
5. Persist required authorization audit before allowing the protected action
   when `requireAudit` is enabled.

A principal object is not proof of authentication. Never deserialize an
untrusted principal class or accept a tenant/scope selected by a client.
SystemPrincipal is not a privileged bypass; its allowlist is host configuration
and resource-scope checks still apply. Missing context, repositories,
membership, roles or permission must fail closed.

The SQLite identity adapter is a trusted single-host option. A clustered host
requires a persistence design with concurrency semantics and revocation
visibility appropriate to its deployment. The existing SQLite adapter does
not implement user or organization repositories.

## 3. Revocation governance

Revocation scope is assigned by the embedding host from authenticated context,
persisted immutably on execution/journal/outbox records, and inherited by
dead-letter replay. Legacy rows migrate to compatibility scope `default`;
this value is not evidence of tenant ownership.

Administrative replay is a privileged operator action. The host supplies the
authenticated principal, resolves authoritative event scope, authorizes the
permission, verifies approval/change reference and only then invokes the
durable replay store. Every invocation rechecks authorization. Replay creates
a new event and audit record; the source dead-letter row is not reset.

The SQLite and PostgreSQL adapters provide database-native scoped keyset pages
with query predicates before LIMIT and signed cursor binding. The snapshot
boundary is an ordering-timestamp ceiling, not a strict insertion snapshot.
The separate authorized paged admin service is still follow-on work according
to the scoped query architecture status. Do not treat raw adapter page access
as an authorized admin endpoint.

Revocation audit delivery is at-least-once. Consumers deduplicate by stable
event ID. A terminal outcome and outbox event are atomic only when the same
adapter implements TransactionalPluginRevocationStore and is supplied for
both execution and audit dependencies.

## 4. Workspace, persistence and recovery boundaries

The shared `alhambra_data` package defines ports. Implementations have
different guarantees and must be selected explicitly:

- In-memory stores are reference/test or ephemeral implementations, not
  crash-durable persistence.
- Pure-Dart `alhambra_data_sqlite` is not automatically an Android/iOS plugin
  implementation. Its package guidance requires a separate mobile adapter
  and platform evidence; never silently fall back to memory/preferences after
  SQLite initialization or write failure.
- `alhambra_data_secure` wraps the upstream Flutter secure-storage plugin.
  Host owns backup exclusions, Keychain accessibility, entitlements, upgrade
  and recovery behavior. A decrypt/read failure is not equivalent to an empty
  session and must not trigger automatic destructive clearing.
- JSONL lifecycle storage is single-process writer only. It tolerates an
  unterminated final append fragment but treats malformed newline-terminated
  records as corruption; keep the authoritative log and backups.
- SQLite lifecycle storage uses WAL and transactional writes. It has explicit
  checkpoint/maintenance APIs, but backup, retention, VACUUM and restore
  scheduling remain host responsibilities.

Composition snapshot persistence is separate from lifecycle event diagnostics.
Snapshots contain declarative composition state, not runtime objects, callbacks,
secrets or binaries. Restore validates a plan but does not execute plugin code
or recreate resources. The host rediscovers/verifies installed plugins and
decides whether to reject, defer or explicitly degrade missing contributions.
Unknown schema versions and missing migration steps fail closed. The inspected
documents define a storage port and in-memory reference implementation; do not
infer that a durable snapshot adapter exists without locating and verifying one.

## 5. Plugin installation recovery

The SQLite install journal, lease store and installed-plugin store can
coordinate a local SQLite + filesystem saga. Fencing tokens prevent stale
workers from mutating adapters that atomically check the current token.
Recovery re-inspects evidence, requires operator approval and refuses
destructive automatic action when evidence is contradictory or incomplete.

A recovery operation left after its durable recovery-start claim is surfaced
for manual reconciliation rather than blindly replayed. Manual reconciliation
records an operator conclusion and audit evidence; it does not itself repair
filesystem or installed-record state.

There is no distributed transaction spanning SQLite and filesystem. A lease
expiry alone does not fence a paused worker; each side-effecting adapter must
persist and check the current token. Multi-host use additionally requires an
authoritative clock and storage/lease semantics that meet host coordination
requirements.

## 6. Backup, restore and retention

A complete installation recovery point coordinates three required stateful
components under the same non-empty consistency-group ID:

1. installation journal database (including audit, approval/fencing and
   archive/restore ledger);
2. installed-plugin records;
3. promoted plugin filesystem and ownership evidence.

Alhambra validates manifest inventory and evidence returned by the host
verifier. The host creates backups, coordinates SQLite/WAL handling and
filesystem snapshots, retrieves/verifies immutable archive objects, owns
encryption/signatures/keys, provisions isolated restore targets, sets RPO/RTO,
and retains evidence. A manifest is not a backup; a matching digest alone is
not publisher authenticity; a successful audit-history restore is not a full
environment restore.

Audit archival must verify the durable archive before pruning local terminal
history. Restore is batch-atomic within the local database, does not rewind
operational projections or installed records, and does not make object storage
part of a distributed transaction. Keep backup restore drills separate from
ordinary unit tests.

## 7. Verification inventory and gaps

| Surface | Test entrypoints observed | Evidence gap that remains |
|---|---|---|
| Identity contracts | `alhambra_identity_test.dart`, `alhambra_identity_p11_test.dart` | Host authentication spoofing, production IdP and concurrent revocation. |
| Identity SQLite | `alhambra_identity_sqlite_test.dart` | Real deployment backup/restore, multi-instance consistency and operational encryption. |
| Data contracts | `alhambra_data_test.dart`, `alhambra_data_p12_test.dart` | Adapter-specific crash and platform behavior. |
| Data SQLite | `alhambra_data_sqlite_test.dart` | Android/iOS/Web support and multi-process coordination. |
| Secure storage | `flutter_secure_store_test.dart` | Native process restart, locked device, backup/restore, reinstall and upgrade evidence. |
| Lifecycle JSONL | event-store, runtime, diagnostics, maintenance-audit and shared contract tests | Single-process scope remains; filesystem/power-loss behavior is host-specific. |
| Lifecycle SQLite | event-store and maintenance-audit tests | Backup/restore and operational maintenance are host-owned. |
| Revocation SQLite/PostgreSQL | adapter store, access-audit and archive-restore test suites | PostgreSQL integration tests require a disposable configured database; no test run is claimed here. |
| Installation SQLite | recovery integration, interruption, manual reconciliation and adapter tests | Filesystem adapter and isolated host restore drills remain host evidence. |

Test file presence is not test success. Native, database integration and
restore claims require a linked workflow/device/drill result with toolchain,
platform, adapter and data-version details.

## 8. Adoption rules

- Keep identity, data contracts, platform adapters, lifecycle diagnostics,
  revocation and installation recovery as separate ownership boundaries.
- Use the narrowest adapter matching the deployment: embedded SQLite for
  single-host use; PostgreSQL or another intentionally designed shared store
  for multi-worker coordination.
- Never use UI visibility, principal type, plugin registration or client scope
  as authorization proof.
- Keep durable audit writes before protected reads/actions when the contract
  requires it.
- Treat unknown formats, missing migration paths, failed secure reads,
  contradictory recovery evidence and unverified backup artifacts as failures,
  not empty/default success.
- Do not claim platform or production readiness from package manifests,
  README examples or unit/widget tests.
- Update this map when package manifests, public exports, adapter guarantees or
  host contracts change; include exact source and verification evidence.
