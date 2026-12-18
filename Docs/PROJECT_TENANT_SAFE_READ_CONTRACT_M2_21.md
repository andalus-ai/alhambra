# Project tenant-safe read contract M2.21

## Outcome

The portable `ProjectPortfolioRecord` now has optional `tenantId` and
`workspaceId` projection fields. They remain optional at the general model
boundary to preserve non-security-sensitive and legacy construction paths.

`AuthorizedProjectPortfolioReadPort` is stricter: after authorization and
before returning any data, it rejects every row whose tenant/workspace identity
is absent, blank or different from its bound `ProjectStorageScope`. The same
validation applies to single-project reads. Returned portfolio lists remain
immutable.

## Host query obligations

The host implementation must:

1. Derive the scope from verified authentication and membership context.
2. Apply tenant and workspace predicates inside the actual database/API query.
3. Populate `tenantId` and `workspaceId` from authoritative persisted row
   identity, not from the request scope copied onto the response.
4. Return only records matching those persisted identities.
5. Keep authorization, query filtering and database constraints aligned.

The adapter's returned-row validation is a defense-in-depth check. It does not
prove that the query was correctly filtered, that the host mapped identity
honestly, or that the database has row-level security. Do not synthesize
record scope fields from the requested scope merely to satisfy validation.

## Compatibility

The two fields are additive and nullable for existing callers. Legacy records
can still be constructed and displayed through non-authorized paths, but they
cannot pass through the authorized host adapter until the data source supplies
verified scope identity. This intentionally fails closed rather than silently
treating old unscoped records as belonging to the active tenant.

No database schema, persistence adapter, migration, route or default plugin
selection is introduced by this milestone.

## Tests

Coverage includes exact-scope portfolio and item reads, cross-tenant and
cross-workspace rejection, missing scope identity, mismatched project IDs,
authorization-before-query ordering, denial, authorization service failure,
caller-scope mismatch and immutable results.

Run package validation in the Flutter workspace:

```sh
cd modules/project/ky_project_management && flutter test
cd packages/alhambra_plugin_project && flutter test
flutter analyze
```

Tests are included; execution and CI status must be reported separately.
