# Deployment profile demo plugin contributions M3b

**Status:** Implemented in the application host and plugin API; CI evidence pending.  
**Ownership:** Plugin API owns the opt-in contribution contract; each plugin owns its fixture schema; the host owns storage, reconciliation and reset.

## Contribution contract

Plugins opt in by implementing `DemoDataContributor` from
`alhambra_plugin_api`. A contributor declares a stable plugin namespace,
a monotonically increasing fixture schema version and deterministic
plugin-local `DemoDataFixture` records. Each fixture must explicitly set
`synthetic: true`.

The contract is side-effect free. It does not provide storage access, execute
backend requests, or grant permissions. Plugins that do not implement it are
not included in demo seeding.

## Host composition

The host resolves its platform plugin bundle once and uses the same plugin
instances for demo fixture discovery and plugin lifecycle composition.
Embedding applications can pass domain plugins using
`runAlhambraApp(additionalDomainPlugins: ...)`. The host does not scan
package directories, discover downloaded code, or load arbitrary manifests.

## Persistence and lifecycle

Plugin fixture keys are isolated under `plugin/<plugin-id>/<fixture-id>`;
plugin schema manifests are stored separately. A plugin schema bump replaces
only that plugin's fixture namespace. Removing a selected contributor removes
its fixture namespace from the demo-only store. Ordinary restarts preserve
demo edits when the contributor schema has not changed.

The host's demo reset clears only the dedicated demo-data box and reseeds the
currently selected contributors. It never invokes plugin-owned external reset
operations or clears shared application storage.

Contributor and fixture IDs are validated, duplicate contributors and
duplicate fixture IDs are rejected, future schema versions fail closed, and
non-synthetic fixture payloads are rejected before storage is modified.

## Boundaries

This SPI does not claim that every current domain plugin contributes fixtures.
It provides a stable extension point for plugins to add owned fixtures
incrementally. Contributors should use canonical domain models or stable
serialization contracts, not create parallel demo-only business models.
