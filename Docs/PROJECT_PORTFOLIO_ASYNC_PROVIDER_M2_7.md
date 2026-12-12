# Project Portfolio Async Provider M2.7

Status: **host-injected async provider bridge added; legacy screen migration remains in progress**.

## Changes

- Added Riverpod providers for the host-owned `ProjectPortfolioReadPort` and
  trusted `ProjectStorageScope`.
- Defaults fail closed with an actionable `StateError`; there is no implicit
  demo repository fallback.
- Added asynchronous portfolio and single-record providers backed by the
  M2.6 `ProjectPortfolioReadSession`.
- Scope/adapter changes rebuild the session. Hosts must invalidate the session
  provider when the authenticated scope changes or an explicit refresh is
  required.
- Declared the package's existing Riverpod usage in `pubspec.yaml`.
- Added provider tests for host overrides, fail-closed composition and scoped
  lookup.

## Legacy compatibility

The existing `projectPortfolioProvider`,
`filteredProjectPortfolioProvider` and synchronous screen consumers remain
unchanged in this milestone. They still combine `demoProjectPortfolio`,
locally created records and saved-view preferences. The route registry also
still creates dashboard shortcuts from demo records.

A wholesale provider swap would break synchronous consumers and could change
saved-view, create/edit and persistence behavior. This milestone therefore
adds the safe async host integration path without falsely marking the old UI
as migrated. The next migration must update each consumer and its loading,
empty, error and retry states before deprecating the old providers.

## Host composition contract

The product host must override both read-port and scope providers using trusted
authenticated context. The adapter must enforce authorization; tenant,
workspace and principal identifiers are partition metadata, not permission.
Do not construct scope from URL/query parameters or user-editable form state.
Recreate/invalidate the session on principal, tenant or workspace changes.

## Validation

Added tests cover async host reads, missing host configuration and scoped
single-project lookup. CI and local analyzer/test results are pending; no
successful execution is claimed here.
