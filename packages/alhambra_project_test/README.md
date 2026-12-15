# Alhambra Project test support

A development-only package for validating host implementations of the
Project portfolio read contract. It adds no runtime dependency to Alhambra or
ky_project_management.

## Add to a host's dev dependencies

~~~yaml
dev_dependencies:
  alhambra_project_test:
    path: ../alhambra_project_test
~~~

## Run the conformance suite

Provide an isolated test scope, one known existing project ID and one known
absent project ID:

~~~dart
const suite = ProjectPortfolioReadConformanceSuite();

final result = await suite.verify(
  port: hostProjectReadPort,
  scope: testScope,
  existingProjectId: 'fixture-project',
  missingProjectId: 'fixture-absent',
);
result.throwIfNotConformant();
~~~

The suite checks returned tenant/workspace identity, existing and absent
project behavior, blank-ID rejection, and rejection of cross-tenant and
cross-workspace scopes. Failures use stable machine-readable issue codes.

Run only against disposable test tenants/workspaces: deliberate invalid-scope
calls are made. Fixture IDs must be deterministic and isolated from production.

## Limitations

The suite cannot prove SQL/API predicates, database row-level security, or
honest mapping of returned scope fields from persisted rows. It does not prove
authorization ordering inside a concrete decorator; keep dedicated tests for
authorization-before-query, denial, and policy-service failures. It does not
prove crash recovery, transactions, multi-process races, encryption or
backup/restore. Positive fixture query failures are reported as conformance
failures rather than converted to empty results.
