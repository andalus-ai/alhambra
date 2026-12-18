# Project portfolio keyset pagination implementation (M2.26)

## Scope

M2.26 adds an optional paged-read capability without changing the existing
full-list `ProjectPortfolioReadPort`.

- `ProjectPortfolioPageQuery` carries trusted scope, bounded page size,
  normalized search and an optional cursor.
- `ProjectPortfolioPageReadPort` is independently implementable by hosts.
- `ProjectPortfolioPage` returns an immutable page and optional continuation.
- `ProjectPortfolioCursorCodec` is supplied by the host and is responsible
  for authenticating cursor claims.

## SQLite behavior

The SQLite adapter implements the optional interface with:

- tenant and workspace predicates in the SQL statement;
- page sizes from 1 through 100;
- normalized substring search over persisted JSON `name` and `summary`;
- deterministic `project_id COLLATE NOCASE, project_id COLLATE BINARY`
  ordering;
- keyset continuation, never offset pagination;
- a 15-minute default cursor lifetime, configurable by the host.

The query fetches one extra row to determine whether another page exists.
Only the requested page is decoded and returned. Malformed selected payloads
remain errors.

## Cursor trust boundary

Cursor claims bind format version, tenant, workspace, normalized search,
ordering version, last project ID and expiry. The adapter checks all these
claims on every continuation request. The host codec must authenticate the
token (for example using HMAC with a host-managed key). The adapter does not
ship a default signing key or treat base64 as security.

Cursor validation is not authorization. The host must authorize every page
request independently. The database query still applies tenant/workspace
filters before LIMIT.

## Consistency and limitations

This is keyset pagination over a live dataset. Inserts and deletes between
requests may affect subsequent pages. No repeatable snapshot is claimed.
Search currently covers only Project name and summary. Sorting is fixed; no
client-provided sort field or SQL expression is accepted. SQLite
`json_extract` support must be verified for the chosen engine/build.

The tests use a deterministic in-memory codec only as a test fixture. It is not
suitable for production.

## Validation

The code and tests are committed in this PR, but the environment used to
prepare the change does not have Dart or Flutter installed. CI must run format,
analysis and package tests before this milestone is considered validated.
