# alhambra_plugin_host package instructions

- Keep host adapters at the composition boundary. Reuse existing plugin API contracts and plugin runtime resolution; do not create parallel registries, lifecycle managers, or plugin discovery paths.
- Dashboard adapters must consume contributions already resolved by UiSurfaceResolver, preserving runtime scope, predicates, policy filtering and ordering.
- Require explicit host-owned dashboard metadata. Do not infer user-facing titles, section semantics, authorization or data access from plugin IDs.
- Do not make dashboard visibility a permission check. The application/service boundary remains responsible for tenant scope and authorization.
- Keep alhambra_ui presentation-only; this host package may adapt resolved contributions into its presentation contracts.
- Verify registration disposal removes the corresponding dashboard contribution from subsequent resolution.
- Run formatting, package analysis and focused adapter tests; report actual outcomes.
