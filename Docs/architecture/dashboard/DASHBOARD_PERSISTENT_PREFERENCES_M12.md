# Dashboard Persistent Preferences M12

## Purpose

M12 introduces a host-owned persistence contract for dashboard layout preferences.
It does not make dashboard composition stateful inside `alhambra_ui` and does
not add a database, browser storage or preferences-plugin dependency.

## Contract

`alhambra_plugin_host` exposes:

- `DashboardPreferenceScope`: product ID, dashboard ID, tenant ID, scope type
  (user or workspace), and the corresponding trusted scope ID.
- `DashboardLayoutPreference`: ordered, unique, non-empty section IDs only.
- `DashboardPreferenceSnapshot`: layout, opaque revision and schema version.
- `DashboardPreferenceStore`: load and compare-and-set save operations.
- `DashboardPreferenceCodec`: versioned JSON envelope with an explicit,
  sequential migration chain.
- `InMemoryDashboardPreferenceStore`: test/reference adapter only.

A null expected revision means create-only. Updating an existing value requires
the revision returned by the last load/save. A stale revision returns a conflict
containing the current snapshot; it never silently overwrites concurrent work.

## Scope and security

The scope key includes product, dashboard and tenant even for user preferences.
User and workspace preferences occupy separate partitions. The host must derive
tenant, user and workspace identifiers from its authenticated session and
authorization context; values supplied by a client are not proof of authority.
Workspace writes require host authorization for the workspace. Dashboard
visibility and section IDs are not permission checks.

The host chooses precedence when resolving preferences. This contract does not
implicitly merge user and workspace layouts. A typical host may use an explicit
user override and otherwise fall back to a workspace preference and then the
compiled `DashboardProfile` default.

## Schema evolution

The current envelope is schema version 1 and contains `sectionIds`. Migrations
are pure functions from one version to the next. The codec rejects missing
migration steps, invalid output versions and unknown future schemas. Hosts must
supply migration functions for any historical schema they have actually stored;
no undocumented legacy schema is assumed by this package.

The revision is storage metadata and is not serialized into the layout envelope.
A durable adapter must atomically compare and replace the stored revision/value
pair, and must define revision generation and transaction behavior.

## Ownership and limitations

- `alhambra_ui` continues to own compile-time `DashboardProfile` and rendering.
- `alhambra_plugin_host` owns the preference port and scope semantics.
- The application host owns authentication, tenant/workspace authorization,
  precedence, persistence adapter selection, backup and retention.
- A production adapter may use `alhambra_services` settings or `alhambra_data`
  storage at the composition boundary, but must add atomic revision semantics;
  the existing generic key-value and settings contracts alone do not provide
  compare-and-set.
- The in-memory reference adapter is not durable and is not safe across isolates
  or processes.

## Validation

Focused tests cover scope validation/isolation, immutable ordered IDs, schema
round-trip and migration, unsupported versions, create/update, stale revision
conflicts and preservation of the authoritative value after conflict.
