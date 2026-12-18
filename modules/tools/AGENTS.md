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
- Layer visibility and locking are generic editor-node metadata; hidden nodes are not painted or hit-tested, and locked nodes are painted but excluded from direct selection/geometry gestures. Layer reordering changes document draw order in one revision. Do not interpret these flags as domain authorization or operational state.
- Object names are optional editor labels; component kind remains the extension dispatch key. Flat group IDs are editor-only visual metadata, not nested domain aggregates. Group/ungroup, multi-duplicate and multi-delete must be atomic document operations.
- Duplicate nodes receive new editor IDs, preserve visual properties and labels, reset to visible/unlocked, and clear domain entity and group references. Never duplicate business records from the shared editor.
- Undo/redo is local snapshot history. Preserve it when the host echoes the exact document snapshot emitted by the editor; reset only when an external document snapshot replaces the editor's current state. Hosts still own durable persistence and concurrency.
- Names and group metadata are in-memory until a versioned canonical persistence schema and migration are defined. Asset palette/inspector previews use the M14d host-resolved resolver contract.
- M14e defines pure-Dart image placement and canvas background contracts. Store immutable asset ID/version references, normalized crop, fit, opacity, rotation/flips and export inclusion; backgrounds support solid, gradient, pattern and image variants. Do not store URLs or bytes.
- Image/background contracts remain extension metadata until an explicit document/floor envelope migration is approved. Hosts must include explicit node-to-asset usage in portable packages.
- The canvas painter remains synchronous. Resolve exact asset versions before rendering; never initiate I/O or decode images inside LayoutNodePainter. Folders/hierarchical groups and durable asset lifecycle remain separate concerns.
- Canonical persistence uses `CanonicalLayoutCodec` with schema `alhambra.layout.document` version 1. It round-trips ordered nodes, editor names/groups, visibility/locking, geometry, optional domain references and opaque JSON extension properties. It excludes local revisions, selection, viewport and history.
- Keep `LegacyLayoutCodec` as the lossless legacy compatibility path; never silently rewrite legacy consumer payloads through the canonical mapper. Production migration requires real saved-layout exports and serializer characterization from every consumer.
- Asset metadata uses `LayoutAssetReference` and `LayoutAssetManifest` (schema `alhambra.layout.assets` v1). References use stable IDs, not URLs or paths; the manifest is unique by asset ID and separate from node draw order. Hosts validate node asset references against the manifest.
- Asset upload/download, MIME sniffing, malware scanning, hashing/verification, tenant authorization, storage, signed URLs, offline caching, retention and garbage collection belong to host adapters. Never put bytes, credentials, signed URLs or absolute paths in layout core.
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
- Registration is host/editor-instance scoped; reject duplicate extension IDs and kinds deterministically. `LayoutComponentRegistry` is immutable and must never become a global mutable singleton.
- Renderer callbacks are synchronous paint-only functions. They receive a node, world-space bounds, selected state and scale; they must not perform I/O, mutate documents or retain the canvas.
- `layout_archive` is an optional ZIP adapter. It uses `layout/package.json` plus base64url-encoded stable asset-ID entries under `layout/assets/`; never use display filenames or raw asset IDs as paths.
- Archive import must reject unexpected/duplicate entries, directories, unsupported package versions and integrity mismatches. Apply compressed, index, per-asset, expanded-size, asset-count and entry-count limits before presenting an import preview.
- Archive metadata is decoded in-memory today. Check declared uncompressed entry sizes and cumulative expanded-size budget before reading/decompressing each entry. This bounds declared output but is not a complete hostile-file defense; hosts must quarantine/inspect hostile files away from latency-sensitive UI isolates and enforce upload limits. Do not claim streaming-safe import.
- Import preview is not activation. Hosts own file pickers, storage, tenant/user authorization, MIME sniffing, malware scanning, durable staging, conflict handling, transactional activation and cleanup.
- Dashboard charts reuse existing Tenun integration.
- Restaurant capacity, clearance, walls, doors and access routes belong to Restaurant spatial services, not generic geometry.

## Migration and validation

- Do not move/delete legacy builder trees until imports, routes, providers, persistence formats and downstream consumers are traced and characterization tests pass.
- Require real saved-layout exports and serializer comparisons before consumer migration; characterization fixtures are not production evidence.
- Run formatter, analyzer and tests in the owning package/workspace. Report checks not executed explicitly.
- M4-M21 tests are authored but must not be described as runtime-verified until run in the actual checkout.
- Validate layout_editor with Flutter tooling as well as both pure-Dart dependencies; report unavailable runtime checks explicitly.
- Validate both layout_core and layout_editor_core packages in the owning checkout, including path dependency resolution, formatting, analysis and tests.


## Flutter canvas package

- Reuse `alhambra_layout_editor` for Flutter editor surfaces; do not create a separate canvas implementation inside Restaurant, POS or Dashboard.
- Register extension-owned renderers through a per-editor `LayoutComponentRegistry`; never use a global mutable registry or universal component enum.
- Keep unknown component kinds visible and diagnosable; never coerce them into a different kind.
- Renderer builders receive the opaque `LayoutNode`; extension packages own interpretation of their namespaced properties.
- Canvas selection and gesture history are local UI state. Hosts must persist resulting documents and perform domain validation.
- The current canvas supports tap and Shift+tap multi-selection, atomic group movement, empty-space pan, pinch zoom, grid and smart alignment snapping, extension renderer dispatch, single-node corner resize, multi-selection group corner resize, six alignment commands, horizontal/vertical distribution, and a layer panel for visibility, locking and z-order, plus object rename, duplicate, delete, flat grouping and undo/redo. Arrange commands are available through a visible toolbar and Ctrl/Cmd+Shift keyboard shortcuts. Layer visibility/locking are editor metadata, not domain authorization; group transforms and arrange operations remain editor geometry only. Restaurant physical constraints remain domain-owned.
- Do not commit history or emit durable persistence writes per pointer frame; commit one completed gesture as one history operation.

## Asset preview integration (M14d)

- Resolve assets through host-injected LayoutAssetPreviewResolver; require an
  immutable asset ID/version and explicit rendition ID.
- Resolvers enforce tenant/workspace authorization and must never trust URLs
  or local paths embedded in LayoutNode properties.
- Keep preview provider caches bounded and version/rendition keyed. Invalidate
  on permission changes; clear on logout and tenant/workspace changes.
- Cache provider futures only; let Flutter ImageCache own decoded image
  lifecycle. Do not retain or manually dispose ui.Image objects in the shared
  editor cache.
- Keep LayoutNodePainter and CustomPainter synchronous and side-effect free.
  Never perform network/storage I/O or await asset resolution from a painter.
- Use LayoutAssetPreview in Flutter palettes/inspectors for loading/error
  states. Do not claim canvas image/background nodes until snapshot,
  invalidation, hit-testing, crop/rotation and lifecycle contracts exist.


## Import staging (M22)

- Reuse optional package modules/tools/layout_import (alhambra_layout_import) for portable package import orchestration; do not add staging logic to layout_core or layout_archive.
- The dependency direction is layout_import -> layout_archive -> layout_core. Keep all three framework-neutral and free of filesystem/network/database/Flutter/provider dependencies.
- LayoutZipArchiveCodec creates a validated in-memory preview only. LayoutImportSession then coordinates inspect -> stage -> resolve -> validate -> commit, or cancel/rollback.
- Host adapters own quarantine storage, authentication, tenant/workspace authorization, MIME sniffing, malware scanning, deduplication, extension-aware reference rewriting, domain validation, transactions, idempotency, audit and cleanup.
- Resolve every host-reported conflict explicitly. keepExisting requires compatible verified content; replaceExisting must update references in the same activation transaction; keepBoth requires a distinct stable asset ID and host/extension rewriting of opaque node properties. Never infer semantic references from generic properties or filenames.
- Host activation must atomically activate the document and assets and be idempotent by stable session ID. Reconcile uncertain outcomes before retrying. Cancellation only applies before activation.
- Stage tokens and activation receipts are opaque host values; never expose storage keys, credentials, signed URLs, absolute paths or tenant identifiers.
- Import previews, validation reports and staging sessions are not persisted domain records. No consumer migration or automatic legacy conversion until real saved-layout fixtures and characterization tests exist.


## Synchronous image rendering (M14f)

- `layout_editor` exposes `LayoutResolvedImageSnapshot`, an immutable
  exact-version lookup of already-decoded Flutter images. Hosts retain
  ownership of decoded `ui.Image` instances and own disposal/invalidation.
- Pass `canvasBackground` and `resolvedImages` together to
  `LayoutEditorCanvas` to paint solid, gradient, pattern or resolved image
  backgrounds synchronously before grid and nodes.
- Register `LayoutImageNodeRenderer.create(snapshot: ...)` for
  `layout.image`. Placement JSON is read only from the namespaced
  `layoutImage` extension property. Invalid/unresolved references render a
  placeholder.
- No resolver, Future, decode, network/storage access or `ui.Image`
  construction is permitted inside `LayoutNodePainter` or
  `CustomPainter`. The snapshot is a frame input, not an asset cache.
- Hosts rebuild snapshots when resolved versions change and must not paint
  images after disposal. Preserve existing renderer callback signatures.


## Image/background inspector ownership (M14g)

- Use shared `LayoutImageInspector` and
  `LayoutCanvasBackgroundInspector` for generic image/background presentation
  fields. Do not create parallel inspector widgets in Restaurant/POS/Dashboard.
- Inspectors are callback-driven and emit validated immutable contract values;
  they do not persist documents, mutate domain entities or create durable audit
  records. The host owns atomic document/floor-envelope updates and undo entry
  boundaries.
- Asset identity/version selection belongs to the host asset library. The
  background inspector preserves gradient stops and image references; a host
  picker/gradient-stop editor may be composed alongside it.
- On mobile, place inspectors in a scrollable bottom sheet or side sheet; on
  wider screens use a persistent inspector pane. Keep touch controls usable.


## Asset library (M23)

- Reuse existing core LayoutAssetMetadata/Codec, LayoutAssetVersionRef, LayoutAssetImportPolicy, LayoutAssetPreviewSpec/Presets and LayoutAssetManifest; do not create parallel metadata, licensing, provenance or preview schemas.
- Use optional pure-Dart package modules/tools/layout_asset_library (alhambra_layout_asset_library) for catalog snapshots, hierarchical collections, immutable version sequencing, explicit reference indexes and garbage-collection proposals.
- Asset IDs remain stable across immutable versions. Never mutate content behind a published version or silently retarget existing layout references.
- Collection membership pins an exact version. Parent collection links must be acyclic; folders are organizational metadata, not authorization boundaries.
- External usage must come from authoritative consumer adapters. Do not infer usage by parsing opaque extension properties or filenames.
- Hash equality is only a deduplication signal; never merge or expose assets across owner scopes/tenants without host authorization and policy.
- Garbage-collection planning never deletes bytes. Hosts recheck references, legal holds, retention, tenant authorization and concurrent writes in the same transaction as deletion.
- Hosts own persistence, search, upload/download, MIME/signature inspection, hashing, malware scanning, previews, audit, retention and storage-provider integration. Keep credentials, URLs, paths and bytes out of shared core contracts.
- No production consumer migration until authoritative reference-index adapters and real saved-layout fixtures are characterized.
## Interactive image editing (M14h)

- Reuse the shared editor and `LayoutImageCropEditor`; do not introduce a
  second canvas, viewport or gesture engine.
- Crop values are normalized source-image coordinates. Never apply crop deltas
  to Restaurant world geometry, floor dimensions or node bounds.
- Hosts may pass a pre-resolved preview widget. The crop editor must not resolve
  assets, decode bytes, read URLs/paths or perform I/O.
- Treat pointer movement as transient preview only. Commit one immutable crop
  update/history entry after a completed gesture; preset selection is one
  atomic update. Never persist every pointer frame.
- Aspect-ratio presets must account for source pixel dimensions; preserve the
  source asset ID/version and all unrelated image presentation properties.
- Host owns document persistence, undo grouping, authorization, calibration
  metadata and conflict handling. Keep image calibration distinct from canvas
  scale and Restaurant millimetre geometry.


## Asset processing (M24)

- Use optional pure-Dart package modules/tools/layout_asset_processing (alhambra_layout_asset_processing) for processing profiles, immutable rendition metadata and job lifecycle contracts. It depends on layout_core only; do not put codecs or worker runtimes in layout_core.
- Every job pins an exact source asset ID/version and a versioned processing profile. Renditions must retain that exact source pin and profile version; reprocessing creates new rendition identities and never overwrites published outputs.
- Reuse LayoutAssetVersionRef and existing asset metadata/preview contracts. Do not introduce a parallel asset identity or preview schema.
- Jobs expose queued/running/succeeded/failed/cancelled states, bounded attempt counts, retryable failure classification and cooperative cancellation. Durable queueing, leases, backoff, dead-letter handling and idempotency-key uniqueness belong to the host.
- Rendition metadata contains MIME type, byte length, SHA-256, optional dimensions, purpose and profile version only. Never store bytes, URLs, paths, credentials or storage keys in shared contracts.
- Host adapters own signature/MIME verification, malware scanning, safe image decoding/resizing, SVG sanitization, custom shape validation/rendering, texture processing and 3D parsing/preview/LOD generation. Run untrusted decoders in bounded workers or isolated processes; enforce CPU, memory, pixel, decompression, parser and output-size limits.
- Verify generated bytes and digest before atomically publishing rendition metadata. Hash equality is not an authorization grant or cross-tenant deduplication rule.
- Keep processing asynchronous and off UI isolates. The package defines contracts only; it does not schedule work, access storage/network, or choose codec/3D engines.


## Raster processing adapter (M25)

- Use optional package modules/tools/layout_asset_raster (alhambra_layout_asset_raster) for concrete raster thumbnail, preview and optimized PNG generation. It depends on layout_core, layout_asset_processing and the image codec package; never add image codecs to layout_core.
- The adapter accepts an exact LayoutAssetVersionRef and host-provided source reader, atomic rendition-batch publisher, SHA-256 function and rendition ID factory. The host reader is responsible for tenant authorization and exact source-version resolution; the publisher must commit all renditions or none.
- Supported signatures: PNG, JPEG, GIF, WebP, BMP and TIFF. Animated inputs are reduced to the decoder's first frame; do not imply animation preservation.
- Output is PNG, aspect-ratio preserving and never upscaled: thumbnail max side 320, preview max side 1280, optimized image max side from profile.
- Enforce source-byte, decoded-pixel, profile-dimension and output-byte limits. The decoded-pixel check is post-decode; hosts must run decoders in bounded workers/isolates with process-level CPU/memory limits and bounded concurrency.
- Stage output bytes and verified metadata, then atomically publish the complete rendition batch. Never expose partial output batches, mutate source asset bytes or reuse an old rendition identity for new output.
- This adapter does not sanitize SVG, process vector shapes, or decode 3D models. Keep those in separate optional adapters.
## Image calibration and precision transforms (M14i)

- Store image calibration as optional image-placement metadata tied to the
  placement's immutable asset ID/version. Preserve backward decoding when the
  calibration field is absent.
- Calibration endpoints are normalized against the original source image;
  pixel dimensions must come from trusted inspection of the exact rendition.
- Convert only between source pixels and physical millimetres. Never derive
  scale from viewport zoom, crop overlay dimensions or Restaurant floor scale.
- Recalibrate or invalidate when the asset version/rendition changes. Do not
  silently reuse stale source dimensions.
- Precision rotation and physical-size inspectors are callback-driven. Hosts
  apply a submitted node size/rotation as one atomic geometry/history update.
- Do not let image calibration resize the Restaurant area, floor or other
  unrelated objects. Persistence, permission checks and revision conflicts
  remain host responsibilities.


- M14j LayoutImageCalibrationEditor is a shared presentation component for two-point image calibration. Hosts must supply the full uncropped preview and trusted dimensions for the exact immutable asset rendition. Keep marker coordinates normalized to source-image space; never derive calibration from viewport, crop, node bounds or Restaurant floor coordinates. Preview callbacks are transient; commit once per completed gesture. The host owns atomic document/history updates and asset-version invalidation. Do not add a second canvas, viewport, image resolver or gesture engine.


## Safe vector/SVG processing adapter (M26)

- Use optional package `modules/tools/layout_asset_vector` (`alhambra_layout_asset_vector`) for SVG sanitization through the M24 `LayoutAssetProcessor` contract. Keep XML parser dependencies out of `layout_core`.
- Treat SVG as active, untrusted XML. Enforce source-byte limits and reject DTD/entity declarations before parsing.
- Rebuild SVG from a strict element/attribute allow-list. Reject scripts, event handlers, style/CSS, foreignObject, hrefs, text, unknown elements/attributes and external resource references.
- Allow only same-document `url(#id)` references; require unique IDs and validate every referenced ID exists.
- Require finite positive viewBox dimensions and enforce output-byte, element-count, nesting-depth and processing-profile dimension limits.
- Stage sanitized bytes and immutable rendition metadata; publish through one atomic host callback. Cancellation before publication must leave no visible rendition.
- Hosts own authorized exact-version source reads, malware scanning, worker/isolate execution, CPU/memory limits, concurrency, SHA-256, durable storage and tenant authorization.
- This adapter does not rasterize SVG or create previews. Unsupported SVG features are rejected; do not silently pass through unknown XML or add arbitrary CSS/rendering features.
- Keep custom shape validation/rendering and 3D model processing in separate optional adapters; never add SVG, raster or 3D engines to `layout_core`.


## Custom shape assets (M27)

- Reuse core `LayoutShapeDefinition`, `LayoutCompositeShapeDefinition`, `LayoutPathCommand` and normalized 0..1 coordinates. Do not create a parallel path/shape geometry model.
- Use optional pure-Dart package `modules/tools/layout_asset_shape` (`alhambra_layout_asset_shape`) for the `alhambra.layout.shape` v1 codec, strict validation, catalog snapshots and canonical processing renditions.
- Composite parts pin exact shape asset ID/version references. Catalog validation must reject duplicate identities, missing versions, dependency cycles and configured command/part/depth budget violations.
- Keep the shape catalog a host-supplied validation snapshot, not a replacement for tenant-scoped persistence or authorization.
- Shape processing canonicalizes JSON only. It does not render Flutter Paths or previews; preview rendering is a separate optional adapter.
- Hosts own source authorization, storage, hashing, audit, atomic rendition publication and catalog persistence. Keep bytes, URLs and storage credentials out of core shape definitions.


## Custom shape preview rendering (M28)

- Use optional package `modules/tools/layout_asset_shape_preview` for PNG previews of the existing normalized path/composite shape contracts. Reuse `layout_asset_shape`; do not create a second geometry model.
- Resolve composite dependencies by exact asset ID/version through a host-supplied validated `LayoutShapeCatalogSnapshot`. The source definition and catalog root must match exactly.
- Render move/line/quadratic/cubic/close commands and normalized composite placement/rotation only. Keep this separate from interactive Flutter canvas rendering and domain physical validation.
- Enforce maximum canvas dimensions (4096), curve subdivisions (64), total flattened segments (100,000) and composite part visits (10,000) during traversal/flattening, not only after allocating intermediate data. Require a minimum 64-pixel profile size. Keep processing off latency-sensitive UI isolates.
- Publish preview bytes and immutable rendition metadata atomically. Hosts own source authorization, catalog resolution, storage, hashing, tenant isolation and worker scheduling.
- Do not treat preview pixels as source geometry or use them for Restaurant clearance/capacity calculations. Keep original normalized vector commands authoritative.
- M14k calibrated physical sizing derives the full source image dimensions
  from `LayoutImageCalibration`; crop does not redefine source physical size.
  Aspect-ratio locking uses the trusted source pixel ratio when calibration is
  supplied, otherwise the current node ratio. Inspector callbacks emit
  millimetres only; hosts must apply each completed edit as one atomic geometry
  and history operation. Keep calibration tied to the exact immutable asset
  version and do not alter Restaurant floor scale.


## Shape assets in the shared Flutter editor (M29)

- Use optional package `modules/tools/layout_asset_shape_editor` to expose M27 shape catalog entries as palette items and register the `alhambra.shape.asset` renderer with the existing per-editor `LayoutComponentRegistry`.
- Persist only the exact shape asset ID/version pin in node properties (`shapeAssetId`, `shapeVersion`); keep path commands and composite definitions in the immutable shape asset catalog.
- Reuse `LayoutShapeDefinition`, `LayoutCompositeShapeDefinition`, `LayoutShapeCatalogSnapshot`, `LayoutNode` and the existing shared editor. Do not add another node model, geometry model, renderer registry or gesture engine.
- Hosts must supply an authorized catalog snapshot containing exact pinned dependencies and rebuild the extension when asset availability changes. Missing exact versions render a visible placeholder; never silently substitute the latest version.
- The extension is generic presentation only. Restaurant owns physical table/seat/clearance/capacity validation; hosts own persistence, tenant authorization, asset retention, migrations and domain binding.


## Shape editing and inspector (M30)

- Reuse `modules/tools/layout_asset_shape_editor` for shape path editing and per-placement presentation inspection; do not add a second canvas, renderer registry, node model or gesture engine.
- Use `LayoutShapePathEditing` for immutable normalized 0..1 path draft edits. Validate each candidate with the existing core shape validator.
- Never mutate or overwrite a published shape asset version. A committed path edit must be published as a new immutable asset version; the host owns version allocation, authorization, persistence and audit.
- Fill, stroke, stroke width and rotation are placement-level node properties. They must not mutate shared shape definitions or physical Restaurant geometry.
- Inspector callbacks are proposals; the host owns document/history commit boundaries and conflict handling. Restaurant retains physical table/seat/clearance/capacity validation.
- Pointer-driven path handles and composite-part transforms must build on the shared editor interaction/history boundary in a later milestone.


## Pointer-driven shape path editing (M31)

- Use `LayoutShapePathEditor` from `layout_asset_shape_editor` for pointer/touch anchor and curve-control editing; do not create a parallel canvas or gesture engine.
- Treat `onChanged` as transient preview state and `onChangeEnd` as the single commit boundary for one drag/undo step.
- Keep path coordinates normalized to 0..1 and use the optional grid snapping provided by the editor.
- Publish edited path definitions as new immutable asset versions. Never overwrite a published version referenced by existing layouts.
- The host owns document/asset history, persistence, authorization, version allocation and audit. Composite-part transforms and topology operations require a separate reviewed milestone.
## Shared rotation interaction (M14l)

- Reuse `LayoutRotationHandle` for rotation input; do not add a second canvas,
  viewport, pointer router or transform engine.
- The host positions the handle relative to the existing selection overlay and
  supplies its center in global screen coordinates. Keep pointer math
  center-relative and independent of viewport zoom.
- Reuse `LayoutRotationSnapSettings` for configurable angular increments and
  thresholds. Normalize angles to [0, 360) and use shortest signed deltas across
  the zero-degree boundary.
- Pointer frames are transient previews only; commit one completed rotation as
  one host-owned document/history operation. Semantic increase/decrease actions
  provide an accessible precision adjustment path.
- Do not add a generic persisted rotation field or alter canonical document
  schema without a separate compatibility/migration review. Preserve all
  unrelated image placement fields, including crop, calibration and immutable
  asset ID/version.

## Shared canvas rotation integration (M14m)

- Integrate rotation into `LayoutEditorCanvas` selection overlay and existing
  scale gesture recognizer; do not nest a second pan/scale gesture engine.
- Calculate rotation around the selected bounds center, with handle hit testing
  in screen coordinates and viewport-independent world angle deltas.
- Emit immutable `LayoutRotationChange` payloads with selected editor IDs and
  base document revision. Preview callbacks are transient; pointer-up emits one
  commit. Semantic precision adjustments emit one commit.
- The host owns selection/revision validation, extension-specific transform
  persistence and one durable/local history operation. The shared canvas must
  not mutate opaque extension properties or persist preview frames.
- Do not silently assume mixed-angle multi-selection policy. The host supplies
  the effective selection angle and defines how individual rotations are
  reconciled.
- Keep canonical document and Restaurant spatial schemas unchanged until a
  separate transform persistence migration is justified by all consumers.

## Generic transform persistence and history (M14n)

- Use `LayoutNode.transform` for generic rotation and normalized pivot.
  Keep position and dimensions in `LayoutNode.geometry`; do not duplicate
  them inside transform state.
- Use `LayoutDocument.transformNodes` for atomic multi-node geometry/rotation
  patches and `LayoutDocumentHistory.commitTransforms` for one undo step.
  Undo/redo must restore the entire selected set as one operation.
- Canonical v1 transform is additive and optional: omitted means zero rotation
  and centered pivot. Default transforms are omitted when encoding. Reject
  non-finite angles and pivots outside [0, 1].
- Keep extension-owned fields (image crop, calibration, fit, opacity, flips,
  asset ID/version) intact when applying a generic transform.
- The shared canvas renders node rotation and inverse-transforms hit testing.
  Hosts remain responsible for validating selection/revision and applying
  committed rotation changes to the document/history in one operation.
- Do not confuse 2D presentation rotation with Restaurant floor scale, physical
  calibration or future 3D transforms.

## Rotation-aware geometry and group operations (M14o)

- Use `LayoutNode.transformedCorners` and `LayoutNode.visualBounds` for
  world-space visual extents. `geometry` remains the unrotated local rectangle.
- Selection bounds, selection outline, resize hit targets, alignment,
  distribution and smart snapping must use visual bounds for rotated nodes.
- Single-node corner resizing maps the pointer delta into node-local axes;
  do not resize a rotated rectangle as if its world AABB were its local shape.
- Group resize uses the group's visual AABB and preserves each node's rotation.
  Keep the group resize operation atomic and validate positive/minimum sizes.
- Use `LayoutDocument.rotateNodes` or
  `LayoutDocumentHistory.commitRotation` for group rotation. Rotate each
  node's local pivot position around one shared world-space pivot and apply
  the same angular delta without discarding per-node pivot settings.
- Default group pivot is the center of selected visual bounds; hosts may pass
  an explicit world pivot. The host validates M14m selection IDs/base revision
  before committing.
- Do not use visual bounds as Restaurant clearance, physical occupancy or
  accessibility validation. Those remain domain-owned spatial policies.
- Keep all calculations in logical world units, independent of viewport zoom;
  screen-space handle hit radii remain constant for touch usability.

## Composite shape editing

- `layout_asset_shape_editor` owns optional Flutter controls for editing a composite shape's individual parts; pure immutable transforms live in `LayoutCompositeShapeEditing`.
- Composite part references are immutable version pins. Move, resize, rotate, duplicate, reorder, align and distribute must preserve each child's exact asset ID/version.
- Reject out-of-bounds part geometry; do not silently clamp or rewrite child references.
- Part ordering is draw order. Reordering must not change child identity.
- The inspector is callback-driven. Pointer/slider movement is transient; hosts commit only completed gestures or atomic toolbar commands to their asset history.
- Publishing any changed composite creates a new immutable asset version. Never mutate a published definition in place.
- Hosts own adding parts from authorized catalogs, persistence, tenant authorization, version allocation, undo/redo, audit and conflict resolution.
- A missing exact child version must remain visible as a broken reference; never silently substitute the latest version.


## Composite part gestures on the shared canvas (M33)

- Keep pointer routing in `alhambra_layout_editor`. Extension-specific gestures must use its custom gesture capture callbacks; never add a competing GestureDetector/canvas or second gesture arena.
- `LayoutCompositePartCanvasInteraction` may capture only a pointer that hits an editable part in the selected composite node. If it declines capture, normal shared-canvas selection, node movement, resize, pan and zoom continue unchanged.
- Convert pointer coordinates through the shared viewport and node transform before interpreting normalized composite coordinates. Respect the node's transform pivot and each part's rotation during hit testing and resize.
- Use immutable transient definitions during pointer movement and commit one completed definition per gesture. Cancel an active part edit when a multi-pointer pinch takes over.
- The handle overlay is paint-only and must ignore pointer input; the shared canvas remains the sole pointer router.
- Preserve exact child asset ID/version references. Hosts own publishing a new composite version, persistence, undo/redo, authorization and audit.


## Composite shape part workflow (M34)

- `layout_composite_part_workflow.dart` owns ephemeral multi-part selection, immutable copy/paste/delete/move/rotate operations and platform-neutral keyboard command intent.
- Persisted composite parts use stable `partId` values. `LayoutCompositePartSelection` and `LayoutCompositePartHierarchy` select by part ID and must survive reorder within the same composite asset version. Invalidate selection when its composite asset version changes or selected parts are removed.
- Clipboard payloads contain immutable part metadata and exact child asset ID/version references only; never embed bytes, URLs, credentials or authorization state.
- Hosts own clipboard integration, keyboard focus/physical key mapping, accessible toolbar actions, command history, immutable asset version publishing and persistence.
- Multi-part commands must be atomic from the host's perspective: one candidate definition and one history/version commit per user command. Validate normalized bounds; reject invalid paste/move rather than clipping or replacing child versions.
- `LayoutCompositePartHierarchy` is a presentation-only, accessible multi-selection tree. Keep it synchronized by stable part IDs; do not persist transient selection state.
## Portable ZIP expanded-size accounting (M15a)

- Count the package index and each asset entry exactly once in
  `LayoutArchiveImportPreview.expandedByteLength`.
- Compare each decoded `ArchiveFile.content.length` with its declared
  `ArchiveFile.size` before accepting the entry; do not add the same entry
  twice to the aggregate.
- Treat `maxTotalExpandedBytes` as an inclusive upper bound: equality is
  valid; only values above the configured limit are rejected.
- The current ZIP decoder materializes the archive in memory before these
  aggregate checks. Do not describe this as pre-allocation decompression-bomb
  protection or streaming-safe import. Untrusted archives require host
  quarantine/worker or server-side inspection.


## ZIP central-directory preflight (M15b)

- Parse ZIP32 EOCD and central-directory metadata before calling the archive
  decoder; reject ZIP64 and multi-disk archives until checked ZIP64 support is
  implemented and tested.
- Enforce entry count, per-index/per-asset declared expanded size, aggregate
  expanded size and configurable compression ratio before inflation.
- Validate local-header signatures, flags, compression method, filename and
  compressed-data bounds against central-directory metadata.
- Reject duplicate entry names and overlapping compressed-data ranges.
- The downstream archive decoder still materializes accepted entries in
  memory; do not describe this as streaming or complete hostile-archive
  isolation.


## Stable composite part identity (M35)

- `LayoutShapePart.partId` is a stable identifier scoped to its owning composite asset version. It is not a child asset ID, editor node ID, or business/domain entity ID.
- Composite shape codec schema v2 requires unique nonblank `partId` values. Continue decoding schema v1 and derive deterministic migration IDs from composite asset ID/version and original part index. Re-encoding upgrades to v2.
- Use `LayoutCompositeShapeDefinition.withStablePartIds` to normalize legacy/in-memory definitions. Hosts should provide globally unique UUID/ULID-style IDs for newly authored parts; deterministic legacy fallback IDs are not a distributed ID generator.
- Every transform, reorder, align, distribute, copy/paste and direct pointer gesture must preserve existing part IDs. New-part APIs require caller-supplied host-generated IDs and validate uniqueness; never silently generate reusable positional IDs for newly authored parts.
- Selection is by stable part ID and survives reorder/immutable edits within the same composite asset version. Clear selection when the composite version changes or a selected part is deleted.
- Inspector and canvas integrations may retain index callbacks for compatibility, but new integrations should synchronize on part IDs. Never persist selection state itself.
## Streaming portable ZIP import (M15c)

- Preserve the existing M20 portable package envelope, manifest, stable asset IDs and ZIP entry names. Keep `LayoutZipArchiveCodec.decode(List<int>)` as the in-memory compatibility path.
- Build a separate streaming import path using the pinned `archive: ^4.7.1` stream APIs; do not implement a second ZIP/DEFLATE decoder.
- M15b preflight is mandatory. Do not bypass it when switching from a byte array to a seekable source; validate EOCD, central-directory and local-header bounds before inflating assets.
- Never use `ArchiveFile.content` in the streaming path. Stream each exact manifest asset to a host-provided bounded staging sink, compute SHA-256 incrementally and verify length/digest before marking it staged.
- Do not construct an all-assets `Map<String, List<int>>` or expose partially verified bytes. Await sink writes to preserve backpressure; bound compressed input, index, per-asset and aggregate expanded bytes, entry count, compression ratio and staging quota.
- Cancellation, truncation, CRC/digest mismatch, quota failure or sink error must abort and clean all partial staging for the session. Source/sink ownership and close semantics must be explicit.
- Streaming preview returns metadata and opaque staging receipts, never storage paths, URLs, credentials or binary payload maps. Preview is not activation; host owns authorization, conflict resolution, transactions, audit and activation.
- Do not claim bounded-memory import until tests demonstrate peak buffering is independent of total expanded package size. Test web and file-backed adapters separately; `InputFileStream` is not a browser API.
- See `Docs/capabilities/tools/LAYOUT_ARCHIVE_STREAMING_IMPORT_M15C.md` for the decision, API boundaries and acceptance gates.


## Composite edit transactions and lineage (M36)

- Use `LayoutCompositeEditSession` for isolated in-memory composite drafts. The source definition and published versions remain immutable.
- Open a session with the exact base composite asset reference and a host-provided optimistic revision. Every preview candidate must retain that base reference and validated stable part IDs.
- Commit only once, after comparing both the current asset ID/version and host revision with the session base. A mismatch is a conflict; reload and explicitly rebase/retry. Never silently apply a stale draft.
- The host supplies the immediate next asset version reference. The commit result carries a single-parent `LayoutCompositeVersionLineage` edge and a new immutable definition; use the existing `LayoutLibraryAsset.addVersion` flow rather than inventing a second version store.
- Cancel discards only the in-memory draft. Preview frames are not persistence writes or undo entries. Hosts own durable undo/redo, revision allocation, persistence transactions, authorization, tenant scope, audit, recovery and publication.
- Do not claim conflict-free multi-editor collaboration. This contract detects stale-base commits; merge/rebase policy is explicitly host-owned.
## Composite part ID enforcement (M36)

- Schema v1 decoding may assign deterministic compatibility IDs from the original serialized index; this is a one-time legacy migration rule only.
- Schema v2 encoding must reject any composite part without a stable, unique, nonblank `partId`. Never synthesize IDs from array positions during encoding.
- Editor transforms must preserve existing part IDs and reject unnormalized legacy definitions. Hosts explicitly call `withStablePartIds` with a suitable ID factory before editing/publishing legacy data.
- Add, duplicate and paste operations require caller-supplied fresh host-generated IDs. Do not generate local positional IDs in shared packages or replace IDs after publication.
- Keep host ID generation separate from child asset IDs, editor node IDs and Restaurant/business entity IDs.
## Seekable archive preflight source (M15d)

- Use `LayoutArchiveRandomAccessSource` for ZIP preflight over a caller-owned bounded random-access source. Require stable length, exact range reads and out-of-bounds rejection.
- Run `LayoutZipArchiveCodec.preflightSource` before any archive decompression. The source is caller-owned; preflight must not close it.
- Keep `LayoutMemoryArchiveSource` and `decode(List<int>)` for compatibility. Do not imply this alone makes the complete import streaming.
- Keep ZIP32-only M15b checks intact. The EOCD tail read is bounded to 65,557 bytes; central/local headers and names are read by range.
- A future async browser source requires a separate async contract; do not force async File/Blob reads into this synchronous interface.
- See `Docs/capabilities/tools/LAYOUT_ARCHIVE_SEEKABLE_PREFLIGHT_M15D.md`.

## Published composite catalog validation (M38)

- A published `LayoutShapeCatalogSnapshot` must reject missing, blank and
  duplicate part IDs within each composite before resolving dependencies.
- Resolve every child shape reference by exact asset ID and version in the
  supplied immutable snapshot; never silently substitute a latest version.
- Keep cycle and maximum-depth checks in the same catalog validation path.
  Do not add a second publication validator with divergent rules.
- Hosts normalize legacy definitions and assemble a complete authorized
  catalog snapshot before publication. The package does not own persistence,
  tenant authorization or publication transactions.
## Direct composite gesture identity validation (M37)

- LayoutCompositePartGesture is public and must enforce the same stable-ID
  precondition as catalog-backed composite editing. Reject missing, blank or
  duplicate partId values at construction; do not rely solely on a host
  catalog having validated the definition.
- Hosts explicitly normalize schema-v1 legacy definitions before creating
  direct gestures. Move, resize and rotation preserve existing part IDs;
  new-part identity remains host-generated through the existing workflow APIs.

## Portable ZIP bounded staging (M15e)

- Keep `LayoutZipArchiveCodec.decode(List<int>)` as the in-memory compatibility path; do not describe it as streaming-safe.
- Any extraction implementation must call `preflightSource` on the exact immutable source subsequently passed to the archive decoder. Preserve all M15b ZIP32, entry-count, size, compression-ratio, duplicate-name, local-header and overlap checks.
- The pinned `archive: ^4.7.1` `ArchiveFile.writeContent(OutputStream)` path is synchronous. A synchronous output adapter is not async backpressure; do not use it for Future-based cloud/browser sinks or claim awaited writes.
- The first extraction path may use only bounded synchronous staging in a worker/isolate. Never block a UI isolate.
- Read the bounded package index into memory, then stream each exact manifest asset to its own bounded staging sink. Do not call `ArchiveFile.content`, `readBytes()` or materialize an all-assets byte map.
- Use a host-provided incremental SHA-256 hasher and verify exact byte length and digest before marking each asset staged. Existing whole-buffer digest callbacks are not sufficient for large streamed assets.
- Abort the current sink and roll back all staged assets on any error. Close decoder entry handles without closing caller-owned sources. Verify lifecycle semantics against the pinned archive version.
- Do not claim bounded-memory behavior until tests demonstrate fixed peak buffering for large assets and no retained decompressed entry content.
- Browser/cloud asynchronous staging requires a separate reviewed async output/decompression adapter. Do not wrap synchronous writes in an async facade.
- See `Docs/capabilities/tools/LAYOUT_ARCHIVE_SYNC_STAGING_M15E.md`.
## Composite draft recovery and publication (M37)

- A recoverable checkpoint must preserve both the original immutable base definition and the latest candidate, plus the exact base asset ID/version, host optimistic revision and UTC timestamp. Do not serialize credentials, storage paths, signed URLs, tenant claims or binary payloads.
- Restoring a checkpoint resumes an editable draft; it does not make the draft current. Always re-check the original base reference and host revision before publication.
- Use `LayoutCompositePublication.prepare` to validate the prospective catalog, including exact child asset versions, missing dependencies, cycles and catalog resource limits, before closing the edit session.
- A failed prospective-catalog validation or stale revision must leave the session open. Do not consume/close a session before all local validation succeeds.
- The returned publication plan is not itself atomic persistence. The host must atomically persist immutable shape payload and metadata through the existing `LayoutLibraryAsset.addVersion` lifecycle and publish the catalog pointer under optimistic concurrency control.
- Hosts own checkpoint storage, encryption, authorization, tenant scope, retention, cleanup, idempotency, transaction isolation, retries and recovery UX. Never claim cross-store atomicity unless the host implementation demonstrates it.
- Retain exact historical child asset versions while referenced. Never rewrite old composites or silently substitute latest child versions.


## Durable composite publication completion (M39)

- `LayoutCompositePublication.prepare` validates the complete prospective
  exact-version catalog, then moves the edit session from `open` to
  `prepared`. The prepared session is locked: no update or cancel is allowed.
- A prepared plan is not durable publication. The host transaction must
  atomically re-check the base asset reference and optimistic revision, append
  metadata through the existing `LayoutLibraryAsset.addVersion`, persist the
  immutable shape payload, and publish the catalog/version pointer.
- Call `plan.complete()` only after the host confirms the transaction committed.
  Call `plan.abort()` after a failed/rolled-back transaction to reopen the same
  unchanged draft for explicit retry. Never complete before durable commit.
- Do not add a second asset-version store, catalog repository, transaction
  manager or persistence adapter to the Flutter editor package.
- The host must handle process crashes between durable commit and in-memory
  completion by reloading authoritative state. Use host idempotency keys and
  transaction isolation; do not blindly replay a prepared plan after restart.
- The convenience `session.commit` is for in-memory-only consumers. Durable
  integrations use the prepare/complete boundary and keep database atomicity,
  authorization, tenant scope, retries and recovery host-owned.
## Collaboration contracts (M38)

- `modules/tools/layout_collaboration` is an optional pure-Dart package for ephemeral editor presence, asset-version-scoped edit leases, fencing-token semantics, change notifications and explicit conflict observations.
- Keep collaboration transport-neutral. Do not add WebSocket clients, polling, timers, database/provider/auth dependencies or Flutter UI to this package.
- Hosts own authenticated transport, tenant/workspace authorization, server time, atomic lease lifecycle, monotonic fencing-token allocation, event ordering/deduplication, privacy, rate limits, persistence and audit.
- Presence and change notifications are hints only. Reload authoritative catalog/version state after reconnect, event gaps or version changes.
- A lease is not authorization. Every publication must atomically validate the current lease fencing token together with the existing M36 optimistic source revision and M37 catalog publication checks.
- Never silently rebase stale drafts or introduce a second version store. Use explicit conflict UX and the existing immutable asset-version lineage.
- Use caller-supplied UTC timestamps for deterministic expiry classification; never read a local clock in pure-Dart collaboration contracts.

## Seekable ZIP decoder input (M15f)

- Use `LayoutArchiveInputStream` to adapt a caller-owned `LayoutArchiveRandomAccessSource` to `archive.InputStream`; it reads exact ranges and does not copy the complete compressed archive.
- Run `LayoutZipArchiveCodec.preflightSource` against the same immutable source before `ZipDecoder.decodeStream`. The source must not change between preflight and decode.
- Input stream subsets share the source but have independent bounded cursors. Closing the adapter must never close the caller-owned source.
- `toUint8List` materializes the remaining window; never call it on a full archive view. Do not claim streaming-safe import from the input adapter alone.
- The adapter only solves compressed-source access. Decompressed entry memory, CRC/SHA verification, bounded output staging, cancellation and rollback remain separate requirements.

## Collaboration runtime adapter (M40)

- Implement `LayoutCollaborationGateway` only in host/domain adapters; keep transport vendors, authentication, tenancy, persistence and server policy outside the reusable collaboration package.
- Use one `LayoutCollaborationSession` per active document/editor session. Explicitly handle `reconnectRequired`; do not assume the stream reconnects itself.
- Reconnect must restore the event subscription before reloading authoritative presence and revalidating each held lease.
- Schedule lease renewal in the host and supply server-authoritative UTC time. Never add timers or local wall-clock reads to the pure-Dart collaboration package.
- A lease is valid for coordination UX only. Enforce owner/session and fencing token atomically in every durable publication, together with M36 optimistic revision and M37 catalog checks plus M39 prepare/complete/abort.
- Treat notifications as invalidation hints. Reload authoritative asset/catalog state; never replay them as document mutations or auto-rebase a stale draft.
- Stop editing when a lease is lost, expires or changes fencing token. Surface an explicit reacquire/conflict flow.
- Release held leases on editor shutdown where possible; server expiry remains the fallback after transport/process failure.
