# POS host evidence-source contract M40

## Purpose

M40 adds a reusable host adapter contract for each existing M34 bootstrap
evidence category and a conservative collector for independently readable
sources. It does not introduce new evidence categories or a second classifier.

## Contract

- Each source declares exactly one existing POSOutboxBootstrapEvidenceKind and inspects only that category.
- Every read receives the trusted tenant/store scope from the host.
- Unavailable, malformed, unreadable or inconclusive reads must return unknown. A source must not infer absence from permission or I/O errors.
- The collector rejects duplicate source kinds at construction.
- Sources are inspected sequentially in declared order. Exceptions are converted to unknown for that source and do not suppress later observations.
- The resulting inventory always has inspectionWasAtomic=false.

## Security and atomicity boundary

This collector is for diagnostics and conservative classification. It can identify an existing store when any source reports positive evidence, but cannot authorize new-store bootstrap. Even a complete set of all-absent observations remains unknown because independent sequential reads do not establish one exclusive lock or serializable transaction.

The existing POSOutboxBootstrapBackend.inspectAndReserveNewStore contract remains the only authorization boundary. A concrete backend must independently prove that it inspects every required source and durably reserves the store under one verified atomic boundary. Do not copy the collector inventory and flip inspectionWasAtomic to true.

## Validation

Added tests for trusted-scope propagation, declared ordering, source exception handling and continued inspection, incomplete inventory, complete all-absent non-atomic inventory, and duplicate source rejection.

Dart tests, formatter, analyzer and dependency resolution were not run in this environment.