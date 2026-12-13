# KY Gantt host integration conformance M16

## Goal

Provide an executable, test-only reference fixture for the Gantt host ports and
a conformance baseline that future Alhambra hosts can adapt to their real
transactional persistence, idempotency ledger, and journal implementations.

The fixture is intentionally in `test/gantt_host_conformance_test.dart`. It is
not exported by the package, not included in production builds, and not a
production persistence adapter.

## Covered invariants

- Repeating the same command with the same tenant-scoped idempotency key and
  identical payload returns the original result without applying the mutation
  twice.
- Reusing a key for a different command payload is rejected.
- Update and delete operations compare the expected task revision against the
  current host-owned task revision and fail with
  `GanttScheduleRevisionConflictException` when stale.
- Schedules, idempotency ledgers, and operation journals are partitioned by
  tenant in the reference fixture.
- A simulated lost response after commit leaves the write-ahead journal entry
  intact. A newly constructed recovery coordinator reconciles against the
  authoritative ledger, recognizes the committed operation, clears the journal,
  and does not dispatch the mutation again.

## Host adapter conformance checklist

A production host adapter should run equivalent tests against its actual
storage and transaction implementation:

1. **Atomic command transaction** — task mutation, idempotency outcome, revision
   assignment, and audit/outbox records commit or roll back together.
2. **Payload binding** — an idempotency key is bound to a canonical command
   payload; a different payload under the same key is rejected.
3. **Tenant and workspace isolation** — command execution, task lookup,
   idempotency lookup, journal reads/writes, and reconciliation all use trusted
   server-side scope. Never trust a tenant identifier supplied only by a UI
   payload.
4. **Optimistic concurrency** — update/delete compare the exact expected
   revision inside the same transaction as the mutation.
5. **Journal durability** — `tryWritePending` is atomic, durable before command
   dispatch, and cannot overwrite another unresolved operation in the same
   journal scope. `clearPending` is conditional on the exact idempotency key.
6. **Authoritative reconciliation** — reconciliation queries the same durable
   idempotency ledger used by command execution. Eventual read models are not
   evidence that a command did or did not commit.
7. **Crash/restart behavior** — test process loss before dispatch, after commit
   but before response, during reconciliation, and after a definitive result
   but before journal clearing.
8. **Schema evolution** — persist the journal schema version and test
   compatibility/migration for every supported pending-command representation.
9. **Authorization and audit** — enforce principal permissions on every
   command and record the required audit/outbox events transactionally.

## Explicit limitations

- The fixture uses in-memory maps. It demonstrates contract behavior within a
  test process; it does not prove disk durability, database isolation,
  transaction semantics, encryption, or production multi-tenant security.
- Its tenant binding is constructor-scoped test context, not a substitute for
  trusted authentication and authorization in a real host.
- It does not add a database dependency or choose a persistence technology for
  Alhambra hosts.
- The Gantt package still defines ports; production hosts must implement them
  and run the conformance scenarios against their own adapters.

## Validation

The new test file has been authored but has not been executed in a Flutter/Dart
runtime in this environment. Run:

```sh
cd modules/project/ky_gantt
dart format test/gantt_host_conformance_test.dart
flutter test test/gantt_host_conformance_test.dart
flutter analyze
```

Do not treat this milestone as CI-verified until those commands and the
repository's required CI workflows pass.
