# Project read-adapter conformance M2.22

## Purpose

Provide a reusable black-box contract suite for host implementations of
`ProjectPortfolioReadPort`. The helper is published inside the repository as
the development-only package `alhambra_project_test`; it does not alter the
production plugin runtime or add a second lifecycle/test framework.

## Usage

Add the package to the host's `dev_dependencies` and run
`ProjectPortfolioReadConformanceSuite.verify` with the host's composed read
port, a trusted test `ProjectStorageScope`, one deterministic existing
project ID, and one deterministic absent project ID.

Run only against disposable test tenant/workspace fixtures. The suite sends
deliberate cross-tenant and cross-workspace requests.

## Checks

- Portfolio records have non-empty tenant/workspace identities matching the
  supplied scope.
- Portfolio project IDs are non-empty and unique.
- The configured existing project resolves to that exact ID and scope.
- The configured absent project returns null.
- Blank project IDs fail with `ArgumentError`.
- Portfolio and single-project reads reject tenant and workspace scope
  mismatches in tenant, workspace and principal identity.

The suite returns immutable, machine-readable issues and can throw on failure
with `throwIfNotConformant`.

## Security and evidence limits

The suite cannot inspect SQL/API query predicates, prove database row-level
security, or prove that a host mapped returned tenant/workspace values from
persisted records rather than copying request scope. Those require backend
integration tests and review of the actual query implementation.

It also cannot infer authorization ordering from the read-port interface.
Every concrete authorized decorator must retain dedicated tests proving:
authorization happens before data access; denial prevents delegate calls;
policy-service errors fail closed; and backend query errors remain observable.
The M2.20/M2.21 adapter tests cover these properties for the reference
authorization decorator, not every host implementation.

The suite does not prove transactions, crash recovery, multi-process races,
encryption, backup/restore or durable isolation. It is one acceptance layer,
not a production certification.

## Validation

Package tests are included for both the reusable suite and its use against
`AuthorizedProjectPortfolioReadPort`. Test execution and CI status are
reported separately from source changes.
