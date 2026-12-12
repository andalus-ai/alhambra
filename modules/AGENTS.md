# Legacy Module Organization Rules

These instructions apply to all paths under `modules/**` and supplement the repository root `AGENTS.md`. More specific package instructions may add constraints but must not weaken these rules.

## Status and classification

The `modules/` tree is transitional and heterogeneous. A directory may be a legacy source tree, nested Dart/Flutter package, standalone legacy application, optional UI contribution, platform adapter, domain capability or vertical/product pack. Do not infer plugin readiness from its name, a `pubspec.yaml`, or a README alone.

Before work, classify the target as one of:
- **Capability:** cohesive domain or application capability that can be selected independently.
- **Presentation contribution:** screens/widgets/views that consume host-owned data and commands.
- **Adapter:** optional integration with platform, device, persistence, networking or external service.
- **Vertical/product pack:** composes capabilities for a business context; does not fork their domain ownership.
- **Legacy host/application:** app shell, route wiring, global providers or persistence composition that must stay host-owned.
- **Shared primitive:** genuinely domain-neutral UI or utility with no product policy.

Record uncertain ownership as an explicit audit question; do not silently relocate it.

## Product composition

Alhambra must support products that select only the capabilities they need, including Commerce-only, POS-only, Project-only and Project + Finance. Therefore:
- Optional capabilities must not become mandatory dependencies of neutral foundations or unrelated product profiles.
- POS composes shared Product/Catalog/Cart/Checkout/Order/Payment/Inventory capabilities; it must not become a second owner of those domains.
- Vertical packs such as F&B, Farmer or Distribution compose reusable capabilities and host adapters.
- Home/Admin/Workspace are reusable shells. Dashboard and other feature screens are optional contributions.
- A host may consume a capability's ports without using its default UI.
- Device integrations are optional adapters; provide a no-hardware or unsupported state where appropriate.

## Plugin boundary

- Reuse Alhambra's existing `AlhambraPlugin`, `PluginMetadata`, `PluginContext`, `PluginPackageManifest` and contribution registrars.
- Plugin implementations are trusted compiled Dart code selected by the host. Do not imply downloaded code execution or sandbox isolation.
- Keep plugin contracts independent of the transitional `alhambra/` application, global Riverpod providers, GoRouter configuration, app service locators and persistence entities.
- Inject narrow read/command ports and immutable DTOs. The host owns concrete services, trusted identity/tenant scope, authorization, routing, persistence and deployment composition.
- Capability declarations, navigation visibility and client-side role flags are not authorization.
- Activation must clean up partial registrations on failure; deactivation must release plugin-owned resources idempotently.

## Consolidation safety

- Search all import/export/part references, route names/deep links, provider registrations, generated code, persisted keys/JSON fields and tests before moving or deleting files.
- Distinguish identical blob content from semantic duplication. Placeholder files, status artifacts, generated metadata and compatibility aliases must not be merged into domain models.
- Do not create a package for every screen or folder. Split only when ownership, dependency direction, independent adoption or release lifecycle warrants it.
- Prefer additive migrations and compatibility exports/adapters. Document the deprecation window and the evidence required for removal.
- Keep package manifests explicit: supported Dart/Flutter range, version, publication policy, dependencies, assets, platform support and tests.
- Keep dependency graphs acyclic. Use a host adapter for cross-capability integration instead of mutual package dependencies.

## Validation

For each changed package:
1. Inspect its `pubspec.yaml`, public barrel, README, local AGENTS instructions, tests and consumers.
2. Run formatter, analyzer and tests in its actual workspace.
3. Test plugin metadata, activation, partial-failure cleanup, duplicate activation and owner-scoped deactivation when it is a plugin.
4. Test host composition without the legacy app/global provider registration.
5. Check route/deep-link, serialization and import compatibility when migrating legacy code.

Report exact commands and outcomes. If a check cannot run because the repository checkout/workspace or SDK is unavailable, say so; never infer success.
