# Project production query readiness M2.23

## Decision

Do not add a pretend production database adapter in this milestone. The current
Project read boundary is host-injected, but the repository does not yet contain
an authoritative Project portfolio persistence/query implementation that can
be safely adapted.

This milestone records the verified boundary and the acceptance contract for
the first real host query adapter. M2.24 should implement that adapter only
after the owning host/backend and its persistence model are selected.

## Current source findings

- `ProjectPortfolioReadPort` exposes only whole-portfolio and single-project
  reads. It does not define filtering, ordering, pagination, cursor semantics
  or snapshot consistency.
- `CallbackProjectPortfolioReadPort` is a convenience delegate. It freezes
  the returned list and normalizes a single ID, but it does not add tenant or
  workspace predicates and is not a database adapter.
- `AuthorizedProjectPortfolioReadPort` authorizes before delegation and
  validates returned tenant/workspace fields. Its own documentation correctly
  requires the delegate to filter the actual query.
- `ProjectPortfolioRepository` in Project Management still serves the
  in-package `demoProjectPortfolio` fixture. It is not an authenticated
  host data source and must not be wired into the compiled production plugin.
- The repository has storage adapters for other capabilities, but none of the
  inspected Project portfolio paths establishes an authoritative durable
  Project query implementation. Do not infer a backend from unrelated storage
  packages.

## Production query adapter acceptance contract

A concrete host adapter must satisfy all of the following:

1. **Trusted scope:** accept the host's immutable tenant/workspace/principal
   scope; never derive it from route parameters, filters, pagination tokens or
   editable UI state.
2. **Query-time isolation:** include tenant and workspace predicates in every
   portfolio and single-record query. Use database row-level security where
   available as defense in depth. A post-query filter is not sufficient.
3. **Authoritative projection:** map tenant/workspace identity from persisted
   row metadata, not by copying the request scope into the response.
4. **Authorization order:** run the existing authorization decorator before
   backend access. Denial or policy-service failure must produce zero query
   calls.
5. **No cross-scope fallback:** missing scope, missing row identity, malformed
   persisted scope or a cross-scope result fails closed; never retry without
   tenant/workspace predicates.
6. **Stable pagination (when introduced):** use deterministic ordering with a
   unique tie-breaker; bind opaque cursors to tenant, workspace, filter,
   ordering and query version; reject tampered, expired or cross-scope
   cursors. Do not use offset pagination as a substitute for a stable cursor
   where concurrent writes can cause duplicates or omissions.
7. **Bounded query behavior:** define maximum page size, explicit filters and
   sort keys, projection fields, cancellation/timeout behavior and backend
   error mapping. Never accept raw SQL, arbitrary field names or unbounded
   client-provided limits.
8. **Snapshot semantics:** document whether multiple pages are snapshot
   consistent or best effort. If snapshot consistency is unavailable, expose
   cursor-expiry/restart behavior rather than implying a stable snapshot.
9. **Observability:** record non-sensitive operation, tenant/workspace
   correlation, duration and outcome. Never log project payloads, credentials,
   cursor contents or personal data unnecessarily.
10. **Lifecycle:** discard cached pages and query sessions on principal,
    tenant or workspace change. A new session revision is not a substitute
    for backend authorization.

## Required test evidence

The owning host must provide integration tests against its real test backend
(or a disposable instance of the same engine) covering:

- tenant A cannot list or retrieve tenant B records;
- workspace A cannot list or retrieve workspace B records inside one tenant;
- a principal with no project-read permission cannot trigger a backend query;
- authorization-service failure cannot trigger a backend query;
- returned tenant/workspace values originate from persisted row metadata;
- malformed/missing row scope is rejected;
- duplicate ordering values do not duplicate or omit records across pages;
- cursor tampering, expiry and cross-tenant/workspace replay are rejected;
- query failures remain distinguishable from an empty portfolio;
- session replacement prevents stale in-flight results from appearing in the
  next authenticated context.

The M2.22 `alhambra_project_test` suite remains useful as a black-box
supplement, but it does not replace backend integration tests or inspection
of actual query predicates. Run its invalid-scope probes only against isolated
disposable fixtures.

## Explicit non-goals

This milestone does not select SQLite, Sembast, Hive, a remote API or another
database; add a Project schema; migrate demo data; wire the demo repository to
the plugin; add writes; or claim production readiness. Those decisions require
the owning host's real persistence and deployment constraints.

## Next milestone

M2.24: select and implement the first concrete host-owned Project portfolio
query adapter, with tenant/workspace predicates in the backend query and
integration evidence. If no authoritative backend is ready, keep the plugin
unwired rather than ship a fake or permissive source.
