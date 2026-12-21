# Documentation structure and ownership

This repository contains a neutral foundation, independently selectable capabilities, legacy modules and product/vertical compositions. Documentation follows those ownership boundaries. The root `README.md` is an entry point, not a storage location for detailed module, API, migration or operational guidance.

## Canonical locations

| Documentation scope | Canonical location | Contents |
|---|---|---|
| Repository overview | `README.md` | What Alhambra is, major paths, ownership and first links |
| Repository-wide agent policy index | `AGENTS.md` | Mandatory invariants, task routing and links to detailed guidance |
| Detailed agent instructions | `Docs/agent-guidance/` | Architecture, security, reuse, engineering, localization and operations guidance |
| Contributor workflow | `CONTRIBUTING.md` | Human contribution workflow |
| Documentation navigation | `Docs/README.md` | Short documentation map |
| Capability/module inventory | `modules/README.md` | Module catalog, classification and links to local docs |
| Capability implementation | `modules/<capability>/README.md` | Current state, ownership, public entry points, dependencies, adoption and local links |
| Capability-specific agent rules | `modules/<capability>/AGENTS.md` | Constraints that apply only to that capability |
| Package contract and adoption | `packages/<package>/README.md` | Package purpose, install/use, public API, platform support and package-local examples |
| Detailed architecture/contract | `Docs/capabilities/<capability>/` | Stable architecture, boundaries, lifecycle, data/command contracts and integration |\n| Capability documentation template | `Docs/capabilities/CAPABILITY_DOCUMENTATION_TEMPLATE.md` | Reusable structure for ownership, layers, contracts, composition, evidence and lifecycle |
| Cross-cutting architecture | `Docs/architecture/` | Composition, dependency direction, security, compatibility and governance |
| Operations and release | `Docs/operations/` | CI, SDK matrix, release, recovery, observability and support procedures |
| Historical milestone evidence | `Docs/migrations/<capability>/` | Dated/milestone implementation notes, audit results and migration evidence |
| Runnable examples | `examples/<example>/README.md` | How to run the example and what contract it demonstrates |

## Agent-guidance structure

`Docs/agent-guidance/README.md` is the index for detailed repository-wide agent instructions. Its topic documents describe how agents must work; they do not replace canonical technical contracts.

- `architecture.md`: ownership layers, dependency direction, host composition and public API/persistence compatibility.
- `security.md`: identity, authorization, plugin side effects, recovery and secure storage.
- `modules.md`: capability classification, reuse-first decisions, product composition and safe consolidation.
- `engineering.md`: implementation conventions, testing layers, architecture scanner and validation workflow.
- `localization.md`: locale ownership, federated module catalogs, fallback and RTL.
- `operations.md`: architecture CI, SDK/platform evidence, compatibility and release policy.

Keep root `AGENTS.md` concise: only repository-wide mandatory invariants, task-to-guidance routing, a small repository map and PR expectations belong there. Do not append detailed procedures or capability-specific implementation notes. A new topic should get a focused guidance document only when it has a distinct owner/audience and durable rules; avoid one-file-per-screen fragmentation.

## Capability contract template\n\nUse [`Docs/capabilities/CAPABILITY_DOCUMENTATION_TEMPLATE.md`](capabilities/CAPABILITY_DOCUMENTATION_TEMPLATE.md) when a capability needs a durable, independently maintained contract. It covers identity/status, owns/does-not-own boundaries, canonical reuse, core/application/atomic UI/composite UI/adapter layers, public contracts, dependency optionality, host lifecycle, security/data ownership, localization/accessibility, platform support, verification evidence, adoption, compatibility and retirement.\n\nThe template is intentionally adaptable: small adapters and presentation contributions may mark irrelevant sections N/A with a reason. Do not create a package, plugin or a separate document folder merely to satisfy the template. Keep a concise capability README as the landing page and link to focused detailed contracts where appropriate.\n\n## Required module README sections

A capability README should stay concise and answer:
1. What capability this is and whether it is production-ready, experimental or still a legacy migration.
2. What it owns, and what it explicitly does not own.
3. Its public package/API or legacy entry point.
4. Required and optional capability dependencies.
5. How a host composes it and supplies ports/services.
6. Tests, platform support and known limitations.
7. Links to detailed design, migration and operational documents.

Do not copy full architecture documents into a module README. Link to the canonical detailed document instead. Avoid duplicating the same contract in README, package docs and milestone reports.

## Document lifecycle and migration

The repository contains a historical flat set of `Docs/*.md` records. Do not mass-move or rename those files in a single pass: existing relative links, PR references and external links may depend on their paths. The capability index groups these records by ownership while they are migrated incrementally.

When moving a document:
- update every in-repository inbound Markdown link in the same change;
- preserve Git history where possible and use a redirect/link stub when external references or old paths must remain valid;
- keep one canonical source of truth and replace duplicate copies with links;
- separate durable contracts from milestone-specific implementation evidence;
- update `Docs/README.md` and the relevant capability/module README;
- validate all Markdown links and code/path references affected by the move.

## Automated governance

The `.github/workflows/documentation-governance.yml` workflow runs the standard-library validator in `scripts/docs/check_documentation.py`. It checks the root `AGENTS.md` size budget, relative links and heading anchors in changed Markdown files, and ownership placement for newly added Markdown documents. The validator has focused unit tests under `scripts/docs/`. It deliberately checks changed documentation rather than requiring an immediate cleanup of every historical link. Use `python scripts/docs/check_documentation.py --all-markdown` for an opt-in whole-repository audit; legacy debt discovered by that broader scan should be fixed incrementally and not hidden by weakening the changed-file gate.

## Writing rules

- Prefer relative links within the repository.
- Use capability names and package names consistently with code ownership.
- Mark proposals, implemented behavior and verified behavior distinctly.
- Include exact commands and outcomes for validation; never imply queued CI is passing.
- Keep secrets, credentials and tenant/customer data out of documentation.
- Do not document a capability as an installable plugin until its package, versioned contracts, host composition, lifecycle cleanup and conformance tests exist.
- Do not create a documentation folder for every screen or subdirectory. Group by independently owned capability, shared contract or operational concern.
