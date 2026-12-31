# Persistence and Bootstrap Capability Ownership Consolidation M41

## Decision

Alhambra must reuse existing persistence, storage, lifecycle, backup, security and recovery capabilities. M41 introduces no generic bootstrap package and renames no existing packages. POS bootstrap remains POS-specific until a second independent domain demonstrates the same abstraction and semantics.

This is an ownership audit and migration policy, not a claim that production POS bootstrap is complete.

## Canonical ownership

| Capability | Canonical owner | Reuse boundary |
|---|---|---|
| Generic local key/value storage | `alhambra_data` | `LocalStore`; do not add another generic key/value contract. |
| Secure secret storage | `alhambra_data` | `SecureStore`; platform protection and cryptographic key policy remain distinct concerns. |
| Structured database and transactions | `alhambra_data` | `Database` and transaction port; concrete engines belong in existing `alhambra_data_*` adapters. |
| Database/platform adapters | `alhambra_data_file_local`, `alhambra_data_prefs`, `alhambra_data_secure`, `alhambra_data_sembast`, `alhambra_data_sqflite`, `alhambra_data_sqlite` | Reuse the adapter whose semantics match; no POS-only generic database layer. |
| Composition snapshot persistence | `alhambra_plugin_api` / `alhambra_plugin_runtime` | Composition graph snapshots only, not arbitrary application-store bootstrap. |
| Composition lifecycle events and maintenance audit | `alhambra_plugin_api` plus lifecycle store adapters | Composition lifecycle history only. |
| Lifecycle store contract tests | `alhambra_lifecycle_store_test` | Shared tests for its specific composition lifecycle contracts; not generic evidence-source conformance. |
| Plugin installation backup/restore contracts | `alhambra_plugin_api` | Plugin-install component vocabulary; do not reuse it for POS or finance business data. |
| Plugin recovery archive/provenance conformance | `alhambra_plugin_test` | Plugin recovery contracts only, not generic persistence conformance. |
| POS outbox persistence port | `alhambra_commerce_pos_storage` | POS outbox snapshot semantics only. |
| POS Sembast adapter | `alhambra_commerce_pos_sembast` | Optional POS adapter; not the canonical Sembast adapter for all domains. |
| POS bootstrap evidence and reservation policy | `alhambra_commerce_pos_bootstrap` | POS-specific evidence vocabulary and policy; host authorization and atomicity remain mandatory. |
| POS cryptographic integration | `alhambra_commerce_pos_crypto` | POS-specific integration; generic secure storage remains with `alhambra_data` and adapters. |
| Backup/recovery archive infrastructure | Existing plugin API/runtime recovery contracts and host-owned domain backup implementations | Reuse only when lifecycle, ownership and consistency semantics actually match. |

## Naming and package rules

1. Keep general storage primitives in `alhambra_data` and its adapter family.
2. Keep POS outbox, POS evidence categories, POS bootstrap policy and POS adapters under the existing `alhambra_commerce_pos_*` names.
3. Do not create parallel packages such as `alhambra_persistence`, `alhambra_bootstrap`, `alhambra_recovery`, or duplicate database/secure-store contracts without a proven gap and at least two real consumers.
4. Do not move code based on lexical similarity. Shared ownership requires equivalent invariants, lifecycle, authorization and failure semantics.
5. Keep contracts engine-neutral and concrete engine integrations in adapter packages. Domain schemas, evidence categories and initialization policies stay with their domain.
6. Require a catalog entry, dependency-closure review, consumer inventory, migration plan and independent consumer tests before extracting a shared package.

## Shared concepts that are not yet shared APIs

Potentially reusable concepts include tri-state persisted-state observations (present / absent / unknown), trusted-scope evidence inspection, atomic inspect-and-reserve coordination, conformance fixtures and failure injection. M41 does not introduce a new public API for these concepts.

POS evidence kinds encode business-specific facts. A generic observation type is justified only when another real domain needs the same semantics. Atomic reservation is a host transaction/locking guarantee; a sequential collector cannot provide it.

## POS production boundary

The POS bootstrap package currently contains a conservative evidence inventory, classifier, source interface and sequential collector. The collector always reports a non-atomic inventory. It can support diagnostics and positive existing-store detection; it cannot authorize a new store.

A production host must implement and independently verify inspect-and-reserve across every required POS evidence source under one lock or serializable transaction. An isolated unit test or an `inspectionWasAtomic` flag alone is not proof.

The Sembast POS adapter is optional and useful as a reference implementation. It does not establish production encryption, key lifecycle, cross-process coordination, platform durability or coordinated backup/restore.

## M41 disposition

- No new runtime package, package rename or compatibility facade.
- No duplicate generic persistence, bootstrap or recovery contract.
- Existing shared storage and lifecycle owners are documented as canonical.
- POS-specific evidence and outbox contracts remain in POS packages.
- Further extraction requires a second concrete consumer and semantic-equivalence review.

## Next implementation sequence

1. **M42 — POS evidence-source conformance:** test the actual Sembast evidence adapter and define host adapter obligations. Reuse existing test infrastructure where appropriate; do not create a generic package solely for POS.
2. **M43 — Atomic host bootstrap:** implement and verify a real host-owned inspect-and-reserve boundary.
3. **M44 — Storage and key lifecycle:** select existing storage/security adapters and close production encryption/key-management gaps.
4. **M45 — Durability and recovery:** prove interruption, corruption, backup/restore and platform behavior against the selected implementation.
5. **M46 — POS application integration:** wire the qualified host implementation.
6. **M47 — Release qualification:** publish only packages whose API, CI, platform and operational evidence meet their declared release profile.

## Validation limits

This is an ownership and architecture decision based on the current repository package graph and inspected contracts. It does not claim Dart tests, formatters, analyzers, device tests or production durability tests were executed. Those must run in repository CI and on supported platforms.
