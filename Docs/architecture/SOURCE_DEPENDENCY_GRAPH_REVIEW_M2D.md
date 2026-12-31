# Source Dependency Graph Review — M2d

Status: **diagnostic inventory captured; dependency and baseline repairs remain gated by ownership and compatibility review.**

## Evidence snapshot

Source of truth: Package Architecture Guardrails run for `main` commit `a994f460e0a09508c984bbc520dff39e392d1ab7`, run [52499983361](https://github.com/andalus-ai/alhambra/actions/runs/52499983361), on 2026-12-29.

The source graph generator completed successfully and uploaded the `alhambra-source-dependency-graph` artifact. The package-boundary checker remains failing; its unit tests passed.

| Measure | Observed |
|---|---:|
| Package manifests | 119 |
| Dart files | 6,185 |
| Import/export/part edges | 27,169 |
| Resolved edges | 26,203 |
| Non-resolved edges | 966 |
| Files with route/provider/persistence markers | 862 |
| Exact-content duplicate candidate groups | 174 |
| Scanner errors | 0 |

The scanner is a literal-URI inventory, not a Dart analyzer, runtime call graph or proof that a candidate is reachable. Duplicate groups are exact-content candidates, not proof of semantic equivalence.

## Non-resolved source graph edges

| Status | Count | Initial interpretation |
|---|---:|---|
| `local-file-not-found` | 958 | Relative URI targets absent from the scanned checkout. Requires source-owner and generated/conditional import review. |
| `package-file-not-found` | 7 | Package URI points to a file not present under the resolved package root. |
| `escapes-repository` | 1 | A path dependency resolves outside the repository checkout. |

The 958 relative misses are concentrated in these source roots:

| Source root | Count |
|---|---:|
| `modules/commerce` | 652 |
| `modules/gallery` | 61 |
| `modules/components` | 56 |
| `modules/finance` | 54 |
| `modules/mobility` | 54 |
| `modules/education` | 48 |
| `modules/admin` | 8 |
| `modules/dashboard` | 8 |
| Other roots combined | 17 |

These counts identify where to investigate first; they do not establish that every missing file is a defect. Legacy source trees, conditional imports, generated sources and literal text that resembles directives must be checked before repair.

### Seven package-file misses

- Six references resolve to `queue_ui` paths that are absent in the current package tree. They occur in legacy Finance inventory/journal-entry sources and a Tools menu-manager source.
- One Mobility passenger test imports a `package:passenger_app` repository file that is absent from the package's current source tree.

Do not restore CRM-owned `queue_ui` files merely to satisfy these imports. First establish whether the importing legacy sources are still supported, identify their canonical capability owner, and inspect their consumers.

### External path dependency

- `alhambra_adapter_batik` declares a path dependency that resolves outside the repository checkout (`../../../../../Tools/Batik/batik_plugin`).

Keep this as an explicit portability issue until the Batik adapter's intended source/release contract is confirmed. Do not guess a replacement path or vendor a duplicate.

## Package-boundary checker drift

The same `main` workflow run reports **57 new** and **355 stale** exact issue signatures against `scripts/architecture/package_architecture_baseline.json`. The checker must remain a failing gate until the new findings are repaired or their ownership is explicitly resolved; no findings are being accepted by this document.

New findings group as follows:

| Area | Count | Review |
|---|---:|---|
| `alhambra_app` → `alhambra_coding_core` | 14 | The host source graph reports imports/exports for this package, but the current `alhambra_app/pubspec.yaml` does not declare it. The committed lockfile contains a historical `0.0.1` path entry pointing to `../../../AlhambraCoder/Community/UI/packages/alhambra_coding_core`; that path is outside this checkout and is not a reproducible dependency contract. Repository/org code search did not locate a canonical source. Confirm whether the sibling AlhambraCoder package still exists and establish its maintained repository/distribution contract before changing the manifest or lockfile. |
| `alhambra_app` generated ObjectBox source → `flat_buffers` | 1 | Verify the generator/runtime dependency contract and generated-file policy. |
| `modules/finance/ky_cashier` | 41 | Legacy POS/cashier source is located under Finance and its manifest omits imported runtime packages (`http`, `intl`, `kays_pos`, `sqflite`, `mailer`, `path_provider`). This is an ownership and package-integrity issue, not a reason to add a broad dependency bundle blindly. |
| `modules/mobility/passenger_app` → `flutter_stripe` | 1 | The app imports Stripe but does not declare the runtime dependency. Confirm the supported Stripe package version and platform configuration before adding it. |

The 355 stale signatures are entries still present in the baseline but no longer emitted by the current checker. They should be removed only as part of a reviewed baseline refresh after the 57 new signatures have been resolved. Do not replace the baseline wholesale or update its counters by hand.

## Ordered remediation

1. **Resolve the `alhambra_coding_core` owner and distribution contract.** Trace the 14 app-host references and the stale lockfile path to the former sibling `AlhambraCoder/Community/UI` workspace. Verify whether that source still exists and establish a reproducible repository or package release contract. Do not treat the lockfile-only path entry as a valid declaration, create a placeholder, or invent a path/version.
2. **Reconcile `ky_cashier` ownership.** POS/cashier behavior belongs to the Commerce/POS capability, not Finance. Determine whether this legacy package is still supported, identify its consumers, and plan a bounded move/retirement with compatibility handling before changing its location.
3. **Repair the passenger Stripe declaration** after confirming the chosen package version, supported Flutter platforms, and lockfile behavior.
4. **Review generated ObjectBox dependencies** against generator output and runtime package requirements.
5. **Triage unresolved relative paths by source root**, starting with Commerce and then Finance/Mobility. Distinguish removed legacy files from missing generated/conditional sources and lexical false positives.
6. **Refresh the exact baseline** only after the new findings have been fixed and the checker demonstrates zero new signatures. Remove only signatures the checker reports as stale.

## Safety constraints

- Do not add all imported packages to manifests without checking whether the source package is still supported and whether the dependency belongs in runtime, dev or generated tooling.
- Do not move POS code into Finance or make CRM's `queue_ui` a shared dependency.
- Do not add `alhambra_coding_core` as an arbitrary hosted/path dependency until its canonical source is verified.
- Do not delete source, public exports, persisted formats or generated files based only on lexical graph results.
- Keep Alhambra's neutral foundation independent from optional domain capabilities and product-specific composition.

## Acceptance

- Every new package-boundary signature has an explicit repair/ownership disposition.
- Baseline contains only current, reviewed migration debt.
- Missing source edges are resolved or explicitly classified with owner and reason.
- Package architecture tests and scanner generation pass; the boundary checker has no new or stale baseline drift.
- Each source migration includes consumer, export, persistence and compatibility evidence.
