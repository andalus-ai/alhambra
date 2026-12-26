# M2-F — Financial report release persistence integrity

## Purpose

Repair the report-release regression suite after M2-E and make the per-store mutation contract explicit before extending it with concurrency and recovery guarantees.

## Findings from merged M2-E CI

The Accounting package validation exposed compile-time failures in the report-release suite:
- The service regression test referenced release-control stage enums without importing their model.
- Awaited-mutation and provider tests used const constructor invocations for model constructors that are not const.
- The package's template Calculator smoke test no longer matched the public ky_accounting barrel, which exports exact posting contracts instead.

These are test-contract failures, not evidence that the awaited persistence implementation passed runtime validation.

## Corrective changes

- Import the canonical `financial_report_release_control.dart` model in the service/provider tests.
- Use non-const model construction where the constructors are not const.
- Replace the stale Calculator template test with a smoke test against the actual exact posting contracts exported by `ky_accounting.dart`.
- Keep the persistence semantics from M2-E: publish Riverpod state only after the injected persistence future completes; failed writes require explicit retry.

## Boundaries and remaining validation

Sign-off and distribution remain separate snapshots and do not form a cross-store transaction. The host storage adapter still defines transaction, encryption, tenant binding, backup/restore and crash-durability guarantees. CI must validate the corrected test suite before any claim of passing behavior.

Repository-wide catalog, architecture-baseline and documentation merge-base failures are tracked separately; this Finance patch must not weaken those validators or absorb unrelated module ownership changes.
