# Alhambra

Alhambra is a neutral, reusable Flutter UI and extension foundation. It provides
presentation primitives, responsive layouts, application shells, plugin
contracts/runtime, and optional infrastructure adapters. Product applications
compose only the capabilities they need; Alhambra does not prescribe a
universal product bundle.

## Start here

- [Documentation map](Docs/README.md) — capability and module documentation.
- [Documentation structure and ownership](Docs/DOCUMENTATION_STRUCTURE.md) — where new guidance belongs.
- [Contributor instructions](AGENTS.md) and [contribution guide](CONTRIBUTING.md).
- [Developer guidelines](Docs/DEVELOPER_GUIDELINES.md).
- [Plugin developer guide](Docs/PLUGIN_DEVELOPER_GUIDE.md).

## Repository map

| Area | Purpose |
|---|---|
| `packages/alhambra_core` | UI-independent primitives |
| `packages/alhambra_profile` | Framework-independent deployment profile contracts and preflight validation |
| `packages/alhambra_ui` | Design system, widgets, layouts and shells |
| `packages/alhambra_plugin_api`, `alhambra_plugin_runtime`, `alhambra_plugin_host` | Plugin contracts, lifecycle and host composition |
| `packages/alhambra_sdk` | Extension-author API |
| `packages/alhambra_identity*`, `alhambra_workspace`, `alhambra_services`, `alhambra_localization` | Optional shared application infrastructure |
| `packages/alhambra_data*`, `packages/alhambra_network*` | Optional infrastructure adapters |
| `packages/alhambra_intelligence` | Optional intelligence integration (not a required foundation dependency) |\n| `packages/alhambra_commerce_pos_*` | Optional Commerce/POS capability packages |\n| `packages/alhambra_supply_chain_inventory_*` | Optional Supply Chain/Inventory capability packages |
| `modules/` | Transitional legacy capabilities and product/vertical contributions; classify each module before migration |
| `examples/` | Runnable host and integration examples |
| `alhambra/` | Transitional standalone host; not the reusable package boundary |

Optional packages and modules must remain independently selectable. A host may
compose Commerce only, POS only, Project only, Project + Finance, or another
explicit capability set. The base UI must not force identity, workspace,
persistence, search, intelligence, or unrelated business capabilities.

## Ownership and composition

- **Alhambra** owns neutral presentation infrastructure, extension contracts,
  plugin lifecycle and generic adapters.
- **Downstream products** own their workflows and domain policy. Product code
  may depend on Alhambra; Alhambra must not depend on downstream products.
- **Hosts** select compiled plugins, supply services/ports, routing, trusted
  identity and authorization. Plugin visibility is not authorization.
- Plugins are trusted compiled Dart code selected by the host; this is not
  arbitrary downloaded-code execution or a sandbox.

See [application host composition](Docs/APPLICATION_HOST_COMPOSITION.md),
[package boundaries](Docs/FOUNDATION_ARCHITECTURE_BASELINE.md), and
[modular product composition](Docs/MODULAR_PRODUCT_COMPOSITION_M0.md).

## Development

This repository contains multiple Dart/Flutter packages. Work from the package
being changed and use its local workspace/path dependencies. Run formatter,
analyzer, unit/widget tests, and relevant host/native integration tests for
each affected package. A successful package test does not prove every
standalone app or platform target is buildable.

Typical checks:

```bash
cd packages/alhambra_core && dart test
cd ../alhambra_plugin_api && flutter test
cd ../alhambra_plugin_runtime && flutter test
cd ../alhambra_ui && flutter test
```

See [Flutter SDK compatibility](Docs/FLUTTER_UI_SDK_COMPATIBILITY.md) and
[package compatibility governance](Docs/PACKAGE_API_COMPATIBILITY_GOVERNANCE.md)
for the executable support matrix and release evidence.

## Product boundaries

Alhambra is not the coding-agent product. Coding-agent screens and workflows
belong in [Cifr UI](https://github.com/andalus-ai/cifr-ui). Low-code/workflow
authoring semantics belong in Wayang; agent runtime and backend execution
belong in Andalus.

## License

Apache License 2.0.
