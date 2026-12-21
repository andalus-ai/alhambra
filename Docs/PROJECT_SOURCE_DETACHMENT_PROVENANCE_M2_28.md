# Project source detachment and provenance M2.28

**Status:** source provenance recovered; downstream repository identity not yet verified
**Audit base:** main at 5dc82e53d3a547ebeb6e98066a7510e2b88616cb

## Finding

The Project package sources were not simply lost or accidentally omitted. Alhambra history contains an explicit commit titled `detach project`:

- Detachment commit: `f489d89e4eef9e2074a83a73e3e888587979a6cd`
- Parent/source snapshot: `663fe7b9af984cab5e0e21b1a44774dba757eadc`
- Git records the detachment on 2026-12-18.
- The parent tree contains `modules/project/ky_project_management`, `modules/project/ky_project_sqlite`, and `modules/project/AGENTS.md`.
- The detachment removes Project milestone documents from their former root-level locations and restructures documentation. The current Alhambra tree should not be treated as the canonical implementation repository for those detached packages.

The historical M2.26 source can be inspected at the parent commit. This establishes provenance, but not the identity, current state, release status or CI health of the downstream repository.

## M2.26 implementation observations from the preserved source snapshot

The historical `ky_project_management` page-read API defines bounded page size (1–100), normalized search text, optional opaque cursor, cursor claims bound to version/tenant/workspace/search/sort/last project ID/expiry, a host-provided authenticated cursor codec, and a separate optional page-read interface that preserves the full-list port.

The historical SQLite adapter implements full-list and page-read interfaces over the shared `alhambra_data.Database` abstraction. It applies tenant/workspace predicates in SQL and uses keyset ordering. Paged reads fail closed when no cursor codec is supplied.

These are source-level observations only. They do not establish passing formatting, analyzer, tests, cryptographic codec quality, production query correctness or mobile durability.

## Correction to the integration plan

Do not recreate detached Project packages under `modules/project` in Alhambra merely to restore the old paths. That would reverse the explicit extraction and create competing sources of truth.

Do not wire Alhambra's Project plugin adapter to guessed package coordinates or a guessed Git repository. The destination repository must be identified from the actual extraction operation or the owning project.

## Required next steps

1. Identify the canonical destination repository for the detached Project packages from the extraction PR/commit or owner-maintained repository catalog.
2. Verify destination package paths, commit ancestry, manifests, public barrels, dependency constraints and CI workflows.
3. Confirm whether `ky_project_core`, `ky_project_management`, `ky_project_sqlite`, Gantt, Scrumboard and the plugin adapter were detached together or split across repositories.
4. Run formatting, analysis and tests in that canonical workspace. Repair the M2.26 formatting failure there, not by changing an unrelated Alhambra copy.
5. Define versioned package dependencies or a host integration package back into Alhambra. Alhambra should depend only on stable public contracts and optional adapters.
6. Keep Alhambra-side composition neutral: the host supplies Project implementation, authenticated context and Numou service adapters by default; alternate service hosts remain injectable.

## Acceptance gates

- [ ] Canonical destination repository identified from authoritative extraction evidence.
- [ ] Source package history and destination tree reconciled.
- [ ] No duplicate in-tree copy is reintroduced into Alhambra.
- [ ] Public package APIs and versions are stable.
- [ ] Formatting, analysis and package tests pass in the destination workspace.
- [ ] Alhambra host integration consumes only published/versioned or explicitly coordinated local package contracts.
- [ ] Tenant/workspace authorization and cursor authentication are tested in the destination implementation and host adapter.

## Non-goals

This milestone does not restore detached code, guess a repository name, publish packages, change dependency coordinates, or claim M2.26 is production-ready.