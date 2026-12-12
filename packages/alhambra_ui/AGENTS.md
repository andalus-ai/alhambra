# alhambra_ui package instructions

These rules supplement the repository root `AGENTS.md`.

- Keep this package presentation-only. Do not add plugin lifecycle, plugin registries, routing policy, persistence, tenant scope, authorization, analytics fetching or service location.
- Dashboard profiles are host-selected presentation configuration. Dashboard section contributions are compiled widget builders adapted by the host from the existing plugin API/runtime.
- Never introduce a second dashboard plugin API, contribution registry or lifecycle. Reuse `alhambra_plugin_api` and `alhambra_plugin_runtime` at the host boundary.
- Keep Dashboard independent from HomeShell and AdminShell. A dashboard may be rendered standalone or placed by a host inside either shell.
- Keep profile selection, trusted scope, permissions, data fetching, and persisted user preferences outside this package.
- Test deterministic ordering, absent optional contributions, duplicate IDs, empty states, responsive constraints and accessibility behavior.
- Run `dart format`, `flutter analyze` and focused widget tests from this package. Report actual outcomes; do not infer CI success.
