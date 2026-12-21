# Agent guidance

This directory contains the detailed instructions that apply to automated agents and contributors across Alhambra. The repository-root `AGENTS.md` is the mandatory entry point and policy index; read it first, then consult the guidance relevant to the task.

## Guidance map

| Concern | Canonical guidance |
|---|---|
| Architecture, dependency direction and composition | [architecture.md](architecture.md) |
| Identity, authorization, plugin trust and recovery | [security.md](security.md) |
| Capability ownership, reuse and legacy-module extraction | [modules.md](modules.md) |
| Dart/Flutter implementation, testing and validation | [engineering.md](engineering.md) |
| Locale, translation catalogs and RTL | [localization.md](localization.md) |
| CI, platform evidence, compatibility and release | [operations.md](operations.md) |

## How to apply this guidance

1. Read root `AGENTS.md` and the nearest local `AGENTS.md` files.
2. Identify the owning package/capability and its canonical contract before editing.
3. Read the relevant architecture/capability document and the target package README.
4. Make the smallest coherent change; preserve public and persisted compatibility.
5. Run the exact checks required by the affected package and platform.
6. Update the canonical technical document and its navigation index when a durable contract changes.

## Source-of-truth rules

- Agent guidance defines required engineering behavior; it is not a substitute for technical specifications.
- Durable contracts belong in `Docs/architecture/` or `Docs/capabilities/<capability>/`.
- Operational procedures belong in `Docs/operations/`; historical evidence belongs in `Docs/migrations/`.
- Package adoption details belong beside the package. Legacy module details belong beside the module.
- Do not copy whole technical documents into this directory. Link to the canonical contract.
- Keep historical milestone records in their existing paths unless a deliberate migration updates inbound links and preserves compatibility.

## Local instruction discovery

Before changing a path, inspect all applicable instructions from the repository root down to the target directory. A local file may add constraints for its subtree. If instructions conflict, preserve the stronger repository-wide security, ownership, compatibility and validation requirements, and resolve the conflict in documentation rather than silently choosing a weaker rule.
