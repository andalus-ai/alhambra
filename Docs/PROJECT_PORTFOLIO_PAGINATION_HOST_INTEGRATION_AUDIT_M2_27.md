# Project portfolio pagination host-integration audit M2.27

**Status:** integration blocked; audit only  
**Base:** `main` at `e0268d1487bf31d8c95e2f79a93a7c7b1122beb2`

## Decision

Do not wire an incremental portfolio UI to the M2.26 page-read API until the canonical Project package source and its public contracts are present and independently verifiable in this repository revision.

The M2.26 PR describes an optional `ProjectPortfolioPageReadPort`, bounded keyset pagination and a host-provided authenticated cursor codec. Its merge status does not, by itself, establish that the corresponding implementation is present in the current source tree or that its checks passed.

## Repository evidence

The current recursive `main` tree contains the Project plugin adapter and Project conformance package, plus the Project capability guide. It does not contain the expected source paths for:

- `modules/project/ky_project_management`
- `modules/project/ky_project_sqlite`
- `modules/project/AGENTS.md`

The capability guide links to the M2.24–M2.26 milestone documents, but those linked files are not present at the inspected paths in the current tree. Treat these as documentation/source drift to reconcile, not as proof that the implementation is available.

The M2.26 workflow run associated with commit `5a671c9abc4bb53fd5ac6b6b1a4c395785f27768` completed with failure. Dependency resolution succeeded; the formatting step failed, and analysis and tests were skipped. No green validation claim is made.

## Required recovery sequence

1. **Recover canonical source:** locate the exact merged commit/tree containing the Project Management and SQLite package implementations. Verify package manifests, public barrels, source files and tests against the actual merge commit.
2. **Reconcile documentation:** restore missing milestone records or correct stale links. Keep the capability guide as an index rather than duplicating implementation details.
3. **Repair formatting:** run the repository-pinned formatter on the affected package sources and tests. Do not suppress formatting checks or broaden exclusions.
4. **Run package validation:** dependency resolution, format, analyzer with fatal infos, unit tests and the reusable Project read conformance suite.
5. **Prove host authorization:** the host must authorize every page request against the current principal, tenant and workspace before delegating. A cursor is never an authorization grant.
6. **Prove cursor integrity:** production hosts provide authenticated encode/decode; validate version, tenant, workspace, normalized filters, sort version, last key and expiry. Reject malformed, tampered, expired or cross-scope cursors.
7. **Prove stale-request fencing:** the UI session is keyed by authenticated session revision and workspace scope. Cancel or ignore late responses after refresh, filter changes, logout or workspace switch.
8. **Only then add UI paging:** preserve the existing full-list API and screen behavior. Add append, retry, refresh and end-of-list states as an additive path; never silently fall back from a rejected cursor to page one.

## Host UI contract

A future paged portfolio controller should:

- own one immutable query state (scope revision, normalized filter, page size and cursor);
- serialize or explicitly coalesce append requests for the same cursor;
- prevent duplicate project IDs across appended pages;
- retain already-loaded pages on a transient append failure and expose an explicit retry;
- clear pages and cursor on scope/filter/sort changes;
- ignore every completion captured under an older generation;
- reauthorize each page through the host's authorized read boundary;
- expose refresh as a new first-page read, not an implicit cursor rewind;
- keep presentation state separate from domain and persistence logic.

## Acceptance gates

- [ ] Canonical source paths and exact merge commit verified.
- [ ] Package manifests and public API exports verified.
- [ ] Formatting passes without exclusions.
- [ ] Analyzer and package tests pass.
- [ ] Cursor codec has production cryptographic integrity and key-rotation policy owned by host.
- [ ] Every page query is tenant/workspace constrained in the actual data source.
- [ ] Authorization occurs on every request.
- [ ] Conformance tests cover cross-tenant/workspace/principal, tampering, expiry, filter mismatch and stable ordering.
- [ ] UI tests cover stale completions, scope switch, duplicate pages, retry and refresh.
- [ ] Android/iOS persistence claims are backed by native integration evidence where applicable.

## Non-goals

This milestone does not add a second plugin manager, global service locator, new database abstraction, implicit signing key, offset pagination, snapshot-consistency promise or default Project activation in the Community host.

## Next implementation milestone

After source recovery and green package validation, implement the scoped paged-read provider/controller and incremental portfolio UI as an additive adapter over the existing host composition. Keep the Project plugin optional and the host responsible for Numou or other backend service integration.
