# alhambra_plugin_host package instructions

These rules supplement the repository root `AGENTS.md`.

- Keep host composition contracts outside `alhambra_ui`; the UI package remains presentation-only.
- Dashboard preferences are host-owned configuration, not authorization grants or plugin manifests.
- Partition every preference by product, dashboard, tenant and explicit user/workspace scope. Never infer trusted scope from a client-controlled preference payload.
- Store only stable section IDs and order. Do not persist widget instances, query results, credentials, tenant authority or plugin payloads.
- Production stores must implement atomic compare-and-set using opaque revisions. A stale write must return the current snapshot and must not overwrite it.
- Keep schema migrations pure, deterministic, sequential and explicit. Reject unknown future versions and missing migration steps.
- In-memory adapters are test/reference implementations only; never claim cross-process or crash durability.
- Do not introduce a second settings system. Integrate the preference port with the host's chosen settings/persistence service at the composition boundary.
- Run formatting, analysis and focused package tests; report actual results and do not infer CI success.
