# Source graph diagnostics independent of boundary validation — M2c

Status: **implemented; CI evidence pending for this change.**

## Problem

The package architecture workflow runs the boundary checker before generating the source dependency graph. The checker intentionally fails when it finds new or stale migration-baseline signatures. Because the graph step was gated by the default success condition, a boundary finding prevented the repository-wide graph and package inventory artifacts from being produced.

That made the most useful evidence unavailable precisely when the checker found a problem.

## Change

- Run source dependency graph generation with `if: always()`.
- Upload the graph artifact with `if: always()`.
- Attempt package inventory artifact upload with `if: always()`.
- Preserve the checker as a required failing step. This does not turn boundary violations into warnings or make the workflow green.
- Reuse the existing scanner and artifact names; no second graph generator or registry is introduced.

## Observed baseline drift

The Package Architecture Guardrails run `52101561508` on the `fix/app-extension-sdk-imports` head reported 16 new and 314 stale issue signatures across 116 discovered packages.

The new signatures fell into three source-level groups:

- `alhambra_app` imports/exports `alhambra_coding_core`, which is not declared as a runtime dependency in its manifest. The referenced package is not present in the repository tree at that snapshot, so this is not safely repairable by adding a path dependency without recovering or replacing the intended owner.
- Generated `alhambra_app/lib/objectbox.g.dart` imports `flat_buffers` without a direct runtime declaration.
- `modules/mobility/passenger_app/lib/main.dart` imports `flutter_stripe` without a direct runtime declaration.

The 314 stale signatures are entries in the existing exact-signature migration baseline that no longer appear in the current scan. They must be reconciled against source history and current ownership before removal; this milestone does not bulk-delete them.

## Validation contract

- Architecture checker unit tests must still pass.
- A checker failure must remain a workflow failure.
- Graph generation and artifact upload must still be attempted after checker failure.
- The compatibility inventory job remains independent.
- Review the resulting graph artifact before choosing any package move or dependency repair.

## Explicit non-goals

- Do not add `alhambra_coding_core` as a guessed dependency.
- Do not suppress or baseline the 16 new signatures.
- Do not bulk-rewrite the 314 stale baseline records.
- Do not move, rename or delete packages in this milestone.
