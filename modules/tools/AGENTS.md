# Layout Builder Tooling Rules

These instructions apply to layout-builder tools under `modules/tools/**` and supplement the repository root and `modules/AGENTS.md`.

## Ownership

- `modules/tools/layout_core` owns pure-Dart geometry, legacy JSON preservation, read-only compatibility views, immutable editing contracts, canonical document persistence, provider-neutral asset metadata and portable package/index validation.
- `modules/tools/layout_editor_core` owns framework-neutral viewport, selection, snapping, arrange commands, group resize and gesture-draft primitives; it depends on `layout_core` and remains pure Dart.
- `modules/tools/layout_editor` is the optional Flutter canvas/presentation package; it owns pointer/touch routing, hit testing, accessibility, rendering and the editor-instance-scoped `LayoutComponentRegistry`. It may depend on both pure-Dart packages but must not move Flutter dependencies into either core.
- `modules/tools/layout_archive` is an optional pure-Dart ZIP container adapter. It depends on `layout_core` and the `archive` package; it owns ZIP entry naming, encoding/decoding, archive structure checks, size limits and import-preview creation. It must not add archive dependencies to `layout_core`.
- POS, Dashboard and Restaurant own separate component catalogs, property schemas, renderers, inspectors, data adapters and domain policies.

## Reuse and dependency direction

- Search both existing layout-builder trees and their consumers before creating another model, provider, widget or adapter.
- Dependency direction: domain extension -> layout core/contracts; editor interaction core -> layout core; Flutter editor -> both pure-Dart packages; archive adapter -> layout core + archive codec; host -> selected extensions, archive adapter and persistence adapters.
- Shared core must remain pure Dart with no Flutter, Riverpod or vertical-domain dependencies.
- Use open namespaced component-kind strings; never add a universal component enum or global renderer switch.
- Editor-node IDs are distinct from domain entity IDs. Duplicate/move/resize/reorder must not mutate domain records.
- Keep viewport transforms, selection, snapping, arrange commands and gesture drafts domain-neutral.
- Update gesture drafts during pointer movement and commit once on gesture completion; never persist or add undo history per pointer frame.
- Keep the editor mobile-first: touch targets and pointer gesture arbitration are first-class. Arrange commands must remain reachable through visible buttons as well as keyboard shortcuts.
- Grid and smart alignment snapping are editor-only geometry aids; never treat them as physical clearance, circulation, accessibility or Restaurant placement validation.
- Keep persistence, authorization, tenant scope, server concurrency, routing and realtime transport in host/domain adapters.
- Layer visibility/locking and flat groups are editor metadata, not domain authorization or aggregates.
- Duplicate nodes receive new editor IDs and clear domain entity/group references. Never duplicate business records from the shared editor.
- Undo/redo is local snapshot history. Hosts own durable persistence and concurrency.
- Keep `LegacyLayoutCodec` as the lossless legacy compatibility path. Never silently rewrite legacy consumer payloads through the canonical mapper.
- Canonical persistence uses `CanonicalLayoutCodec`, schema `alhambra.layout.document` v1. It excludes local revisions, selection, viewport and history.
- Asset metadata uses `LayoutAssetReference` and `LayoutAssetManifest`, schema `alhambra.layout.assets` v1. Use stable IDs, not URLs or paths.
- Portable package/index uses `LayoutPortablePackage`, schema `alhambra.layout.package` v1. The JSON index contains the canonical document, asset manifest and explicit node-to-asset usage index; binary payloads are separate and keyed by asset ID.
- Do not infer asset usage by parsing generic node properties. Extension/host adapters must supply the explicit usage index and validate extension-specific references.
- Package validation requires document/manifest identity match, exact manifest/binary membership, known node and asset IDs, unique usages and no unreferenced packaged assets. Validate byte lengths and declared SHA-256 digests before import activation.
- The host supplies the SHA-256 digest function. Core must not introduce platform APIs, storage/network access, credentials, URLs or absolute paths.
- `layout_archive` is an optional ZIP adapter. It uses `layout/package.json` plus base64url-encoded stable asset-ID entries under `layout/assets/`; never use display filenames or raw asset IDs as paths.
- Archive import must reject unexpected/duplicate entries, directories, unsupported package versions and integrity mismatches. Apply compressed, index, per-asset, expanded-size, asset-count and entry-count limits before presenting an import preview.
- Archive decoding is in-memory today; post-decode expanded-size limits do not fully prevent decompression bombs. Hosts must quarantine/inspect hostile files away from latency-sensitive UI isolates and enforce upload limits. Do not claim streaming-safe import.
- Import preview is not activation. Hosts own file pickers, storage, tenant/user authorization, MIME sniffing, malware scanning, durable staging, conflict handling, transactional activation and cleanup.
- Dashboard charts reuse existing Tenun integration.
- Restaurant capacity, clearance, walls, doors and access routes belong to Restaurant spatial services, not generic geometry.

## Document and history invariants

- `LayoutDocument` and `LayoutNode` are immutable. Operations return new snapshots.
- Node IDs are unique within a document and never derived from business entity IDs.
- Component kinds and extension properties remain open/opaque to core.
- Local revisions are monotonic operation counters only; never treat them as durable audit IDs or server concurrency tokens.
- Never serialize a semantic view or local history as a replacement for the M5 lossless legacy payload.
- Do not invent defaults for missing legacy geometry; preserve raw payload and surface diagnostics.

## Extension quality

- Component definitions own kind versions, property schemas/defaults and domain placement validation.
- Renderer/inspector contributions belong to optional Flutter extensions, not pure-Dart core.
- Registration is host/editor-instance scoped; reject duplicate extension IDs and kinds deterministically.
- Renderer callbacks are synchronous paint-only functions; they must not perform I/O or mutate documents.
- Restaurant physical constraints remain domain-owned.

## Migration and validation

- Do not move/delete legacy builder trees until imports, routes, providers, persistence formats and downstream consumers are traced and characterization tests pass.
- Require real saved-layout exports and serializer comparisons before consumer migration; characterization fixtures are not production evidence.
- Run formatter, analyzer and tests in the owning package/workspace. Report checks not executed explicitly.
- M4-M21 tests are authored but must not be described as runtime-verified until run in the actual checkout.
- Validate `layout_core`, `layout_editor_core`, `layout_archive` and Flutter `layout_editor` in their owning checkout, including dependency resolution, formatting, analysis and tests.
