# Project authorized read adapter M2.20

## Outcome

Adds `AuthorizedProjectPortfolioReadPort` to the compiled Project host
adapter. It decorates an existing host-owned `ProjectPortfolioReadPort` with
the existing Alhambra Identity authorization service.

## Authorization contract

Every portfolio query and every individual-project query is authorized
before the delegate is invoked.

- Permission key: `project:read`.
- Portfolio resource: `project_portfolio`, identified by the scoped workspace.
- Individual resource: `project`, identified by the normalized project ID.
- Organization scope comes from the trusted `ProjectStorageScope.tenantId`.
- Workspace and tenant context are included in the authorization request.
- The authenticated `Principal` must match the principal ID in the trusted
  storage scope.
- The caller's query scope must exactly match the adapter's bound scope.

Denied decisions, authorization exceptions and authorization service outages
fail closed. The delegate is never called in those cases. Error messages do
not expose policy internals.

## Responsibilities that remain host-owned

This adapter is an authorization decorator, not a backend implementation.
The host must still:

1. Obtain the principal from its verified authentication/session layer.
2. Construct the scope from trusted tenant/workspace membership context.
3. Configure `AuthorizationService` with real membership, role and policy
   repositories (or another authoritative implementation).
4. Configure audit persistence where required by policy.
5. Supply a query delegate that applies tenant and workspace predicates to
   the actual data query and returns only records in that scope.
6. Invalidate the plugin and Project provider container on auth-context
   changes.

The adapter cannot prove row-level tenant isolation because the current
`ProjectPortfolioRecord` projection does not carry tenant/workspace IDs.
Filtering remains mandatory in the host query implementation. The
authorization decision is not a substitute for database row-level security.

## Deliberate boundaries

- No fake identity, fallback principal, permissive default authorizer or demo
  backend.
- No implicit mapping from a route parameter to a principal.
- No write permissions or mutation adapters.
- No storage migration, legacy route registration, Gantt or Scrumboard wiring.
- No changes to the standalone Community host's default plugin selection.

## Tests and validation

Tests cover identity/scope mismatch, authorization request construction,
authorization-before-delegate ordering, denial, authorization exceptions,
cross-scope rejection and invalid project IDs. Tests are added but not claimed
as executed locally; CI remains the validation gate.
