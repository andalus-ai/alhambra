# Project portfolio filtering and cursor pagination contract (M2.25)

## Status

This milestone specifies the next read-contract version. It does not claim that the
SQLite adapter or host UI already supports pagination. The existing
`ProjectPortfolioReadPort.readPortfolio` remains unchanged for compatibility.

## Why a versioned contract is required

M2.24 introduced a tenant/workspace-scoped SQLite projection, but its list
operation returns the full workspace portfolio. Adding ad-hoc parameters to the
existing method would force every host adapter to change at once and would make
cursor semantics implicit. Keep the existing read port stable and introduce an
optional paged-read capability implemented by adapters that can prove the
contract.

## Proposed public contract

Add immutable request/result types in `ky_project_management`:

- `ProjectPortfolioPageQuery`: trusted `ProjectStorageScope`, bounded
  `pageSize`, optional normalized search text, and optional continuation
  cursor.
- `ProjectPortfolioPage`: immutable records, optional next cursor, and
  explicit page metadata.
- `ProjectPortfolioPageReadPort`: optional interface with one
  `readPortfolioPage(query: ...)` operation. Do not add pagination methods to
  the legacy interface.

The host must derive scope from its authenticated context. Query inputs must
not accept SQL fragments, arbitrary column names, raw sort expressions or
client-supplied tenant/workspace identifiers.

## Cursor invariants

A cursor is a continuation hint, never an authorization grant. Each page request
must be authorized independently and the backend query must still constrain
both tenant and workspace.

The cursor must bind to:

1. tenant and workspace scope;
2. normalized filter/search expression;
3. a fixed, documented sort definition and sort version;
4. the last row's complete stable ordering key;
5. an explicit expiry and cursor format version.

Reject malformed, expired, cross-scope, filter-mismatched and unsupported-version
cursors with typed errors. Never silently restart at page one after rejecting a
cursor. Cursor contents must not expose secrets or raw records. If a host needs
tamper resistance, it must sign/authenticate cursors with host-managed key
material; base64 encoding alone is not integrity protection.

## Ordering and SQL requirements

- Use deterministic ordering with a unique tie-breaker. M2.24's
  `project_id COLLATE NOCASE, project_id` ordering can serve as a first
  implementation only while the page cursor records both ordering components.
- Apply tenant/workspace predicates and validated filters in SQL before
  `LIMIT`; never fetch the full tenant table and filter in memory.
- Bind all values as SQL parameters.
- Bound page size with a documented default and hard maximum.
- Do not expose arbitrary client-controlled sort fields in the first version.
- Keep missing and malformed persisted rows as errors; do not convert them to
  empty pages.

## Consistency model

The first implementation may provide keyset pagination over a live dataset.
Document that inserts/deletes between page requests can affect which records
appear unless the backend supports a stable snapshot. Do not claim snapshot
consistency without a persisted snapshot/version boundary. Avoid offset
pagination for large or changing portfolios.

## Compatibility and rollout

1. Add the optional contract and conformance tests without changing
   `ProjectPortfolioReadPort`.
2. Implement it in `ky_project_sqlite` using keyset predicates and the exact
   tenant/workspace SQL filters.
3. Add host authorization tests proving authorization runs for every page.
4. Add malformed/expired/cross-scope/filter-mismatch cursor tests.
5. Add deterministic ordering, page-boundary, duplicate-key and mutation-between-
   pages tests.
6. Only then migrate the portfolio UI to incremental loading. Keep the existing
   full-list path available to adapters that do not implement the optional
   interface.

## M2.24 validation follow-up

The merged M2.24 PR's CI did not validate the adapter: the formatting check
failed before analyzer/tests, and the package architecture workflow failed on
pre-existing dependency-boundary violations across multiple modules (including
legacy Project Management files). Do not represent the adapter as CI-verified.
Fix formatting and rerun analyzer/tests in a dedicated validation follow-up;
triage architecture violations separately rather than adding unrelated runtime
dependencies to silence the guard.

## Non-goals

This contract does not define project writes, revisions, audit/outbox behavior,
offline synchronization, database encryption, database-global migration,
authorization policy, or a canonical Project task model.
