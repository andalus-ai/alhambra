# Project module family

This directory contains multiple independently evolving project-related packages and a legacy construction application. It is not one installable package and must not be treated as one monolithic plugin.

## Package inventory

| Path | Intended responsibility | Composition |
|---|---|---|
| `ky_project_core/` | Framework-neutral project identifiers and shared value contracts | Shared by project feature packages |
| `ky_project_management/` | Project portfolio, lifecycle, governance and custom attributes | Optional host-composed capability |
| `ky_project_schedule/` | Reserved owner of generic executable Project schedules (aggregate and command contracts); not yet implemented | Future optional capability; M33 design complete, M34 pure-Dart implementation gate |
| `ky_project_sqlite/` | Optional SQLite adapter over the shared `alhambra_data.Database` contract | Host-selected; never required by remote/API hosts |
| `ky_project/` | Transitional project feature facade and legacy UI | Compatibility/feature facade; inspect public API before use |
| `ky_gantt/` | Schedule timeline and planning interactions | Optional; requires host schedule ports |
| `ky_scrumboard/` | Board and sprint workflow | Optional; board-specific semantics |
| `ky_dashboard_project/` | Project analytics presentation | Optional; requires host analytics provider and optional Tenun chart catalog |
| `ky_proposal/` | Proposal/intake workflow | Optional adjacent capability |
| `ky_meeting/` | Meeting and collaboration | Optional adjacent capability |
| `construction/` | Construction vertical application, BOQ and quantity workflows | Downstream vertical composition, not generic Project Core |

This inventory describes intended ownership from the source audit; it does not assert that every package is independently buildable, plugin-ready or released. `ky_project_schedule/` is a reserved future package boundary, not a directory or implemented package in the current tree.

## Documentation

- [Project capability architecture and milestone index](../../Docs/capabilities/project/README.md)
- [Gantt capability architecture and milestone index](../../Docs/capabilities/gantt/README.md)
- [Project Schedule capability guide](../../Docs/capabilities/project-schedule/README.md)
- [Project M0 inventory](../../Docs/PROJECT_MODULE_PLUGIN_INVENTORY_M0.md)
- [Project M1 plugin contracts](../../Docs/PROJECT_PLUGIN_CONTRACTS_M1.md)
- [Project SQLite query adapter M2.24](../../Docs/PROJECT_SQLITE_QUERY_ADAPTER_M2_24.md)

## Dependency and migration rules

- Keep Project Core free of Flutter UI, persistence, identity profiles, authorization, finance ledger and plugin lifecycle.
- Keep Finance optional. Project budget/planning projections are not accounting postings.
- Do not merge Project tasks, Gantt schedule tasks and Scrumboard work items by name alone.
- Do not make Dashboard the analytics source of truth; query and authorization belong to the host analytics capability.
- Do not move Construction BOQ/quantity semantics into generic Project.
- Trace imports, public exports, route/provider consumers and persisted formats before moving or deleting legacy code.
- Prefer explicit adapters and deprecation windows over breaking public APIs or silently rewriting persisted data.

Run package checks from each package's own directory in the resolved Flutter workspace. See [repository module catalog](../README.md) and [repository-wide guidance](../../AGENTS.md).


## Schedule capability ownership (M32)

The generic Project Schedule domain is a separate optional capability reserved as `ky_project_schedule`; Project Management remains portfolio/lifecycle/governance, Construction retains vertical-specific schedule semantics, and Gantt remains a host-adapted visualization/intent consumer. Do not add task persistence to portfolio snapshots or make Gantt depend on either domain implementation. See [M32 ownership decision](../../Docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md).


## Generic Project Schedule design M33

- [M33 domain design](../../Docs/PROJECT_SCHEDULE_DOMAIN_DESIGN_M33.md)
- [M32 ownership decision](../../Docs/PROJECT_SCHEDULE_OWNERSHIP_DECISION_M32.md)
- [Schedule capability documentation](../../Docs/capabilities/project-schedule/README.md)

The reserved `ky_project_schedule/` boundary remains unimplemented. M33 defines the aggregate, date/status/progress semantics, dependency graph, commands, read projections, Gantt compatibility gap and legacy migration gates. Do not create storage or migrate legacy state in this milestone.
