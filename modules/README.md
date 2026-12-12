# Module and capability catalog

modules/ is a transitional, heterogeneous source area. It contains legacy application modules, capability candidates, adapters, shared UI, and vertical compositions. A directory is not automatically a package or installable plugin.

## Capability and vertical index

| Area | Classification | Local documentation |
|---|---|---|
| commerce/ | Commerce capability family; POS is a composition over shared capabilities | [Commerce module guide](commerce/README.md), [local rules](commerce/AGENTS.md) |
| project/ | Project capability family with multiple independent packages | [Project module family guide](project/README.md), [Project architecture](../Docs/capabilities/project/README.md) |
| finance/ | Optional Finance capability family; current source tree is mixed legacy/application code | [Finance module family guide](finance/README.md), [Finance architecture](../Docs/capabilities/finance/README.md), [local rules](finance/AGENTS.md) |
| dashboard/ | Optional presentation contribution; not a mandatory shell | [Dashboard package guide](dashboard/ky_dashboard/README.md), [Dashboard architecture](../Docs/capabilities/dashboard/README.md) |
| hardware/ | Legacy hardware source tree; not yet a reusable SDK/package | [Hardware module guide](hardware/README.md), [Hardware architecture](../Docs/capabilities/hardware/README.md) |
| distribution/ | Vertical/product composition candidate | [Capability documentation map](../Docs/capabilities/README.md) |
| farmer/ | Vertical/product composition candidate | [Capability documentation map](../Docs/capabilities/README.md) |
| fnb/, coffee/ | Food and beverage vertical/application modules | [Capability documentation map](../Docs/capabilities/README.md) |
| security/ | Security capability candidate | [Identity/security documentation](../Docs/capabilities/README.md) |
| survey/ | Capability candidate | [Capability documentation map](../Docs/capabilities/README.md) |
| gallery/, household/, job/, consul/, tools/, common/ | Legacy or shared areas requiring ownership review before extraction | [Module organization rules](AGENTS.md) |

This table is a navigation aid, not a claim that every listed folder is a standalone package, supported plugin or independently releasable product.

## How to add module documentation

For a capability with meaningful independent ownership, add or maintain a local README describing purpose, ownership, public entry points, required/optional dependencies, host composition, verification and links to detailed design documents. Add a local AGENTS.md only when the capability needs rules that differ from repository-wide guidance.

Keep implementation details and long architecture documents in the capability documentation area, not in this catalog or the repository root README. See [documentation structure](../Docs/DOCUMENTATION_STRUCTURE.md).

## Consolidation rules

- Classify the directory before changing it: capability, presentation contribution, adapter, vertical/product pack, legacy host, or shared primitive.
- Keep capabilities independently selectable; verticals compose capabilities rather than fork domain ownership.
- Do not treat a folder or pubspec.yaml as proof of plugin readiness.
- Trace imports, exports, routes, providers, persisted data and consumers before moving or deleting legacy code.
- Preserve compatibility facades until migration evidence supports removal.
