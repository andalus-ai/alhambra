# Layout archive streaming import decision (M15c)

**Status:** architecture spike / implementation gate. This document records the verified capabilities of the pinned `archive: ^4.7.1` dependency and defines the next implementation boundary. It does not claim that `LayoutZipArchiveCodec` is streaming today.

## Decision

Do not replace the portable package envelope, `LayoutPortablePackage`, asset manifest, stable asset IDs, or ZIP entry naming. Add a separate streaming import path beside the existing in-memory preview API. Keep `decode(bytes)` for small in-memory/web workflows and compatibility.

The streaming path must be based on the pinned archive library's stream APIs, not a second handwritten DEFLATE implementation:

- `ZipDecoder.decodeStream(InputStream)` reads from an archive input stream.
- `ArchiveFile.writeContent(OutputStream)` writes decompressed entry content to an output sink without requiring the caller to obtain a complete `content` byte array.
- `ArchiveFile.close/clear` and the archive stream lifecycle must be handled explicitly.
- The `archive` 4.7.1 package documentation describes file-stream ZIP reading and writing entry contents to an output stream; its 4.7.0 changelog also records lazy central-directory header iteration and streamed ZIP encoding.

These APIs establish a viable streaming direction, but they do not by themselves preserve the M15b preflight guarantee. The current M15b parser accepts a complete `List<int>`; a streaming implementation must replace that dependency with a seekable/bounded random-access source or a carefully reviewed central-directory reader. It must not silently skip preflight.

## Import phases

1. **Open and bound input**
   - Host supplies a seekable source with a known compressed length and bounded random-access reads.
   - Reject compressed length above `maxArchiveBytes` before parsing.
   - The source is caller-owned unless the API explicitly documents ownership transfer.
2. **Preflight**
   - Read EOCD and ZIP32 central-directory metadata without inflating entries.
   - Enforce ZIP32-only policy, disk count, entry count, exact names, duplicate rejection, supported methods, encryption flags, per-entry sizes, aggregate expanded size and compression ratio.
   - Validate local-header offsets, flags, methods, names, compressed-data bounds and non-overlapping ranges.
   - Reject ZIP64 until checked 64-bit arithmetic and fixtures are implemented.
3. **Read and validate the package index**
   - Stream only `layout/package.json` into a bounded index sink.
   - Enforce `maxIndexBytes`, exact declared length and CRC/checksum behavior.
   - Parse the existing M20 index and validate schema, manifest and usage index before accepting asset entries.
4. **Stage assets incrementally**
   - For each manifest asset, require its exact base64url entry name and declared length.
   - Stream decompressed bytes into a host-supplied temporary staging sink; do not build a `Map<String, List<int>>` of all assets.
   - Compute SHA-256 incrementally while writing. Compare final byte count and digest with the manifest before marking the staged asset verified.
   - Bound each asset and aggregate expanded bytes using checked arithmetic. Apply backpressure by awaiting each sink write before requesting more output where the host adapter supports asynchronous writes.
   - Do not expose a staged asset to a consumer before its digest and length have been verified.
5. **Finalize preview or rollback**
   - Require exact manifest/ZIP entry membership; reject extra entries and missing assets.
   - Return an opaque staging receipt/preview containing metadata only, not storage paths or credentials.
   - On cancellation, truncation, CRC/digest mismatch, quota failure or sink error, abort and clean every staged object created by this session.
   - A preview is never activation. Host transaction, authorization, conflict resolution, audit and activation remain in `layout_import` / host adapters.

## Required contracts for implementation

- A bounded seekable archive source: `length`, random-access read, cancellation and deterministic close semantics.
- A host staging sink: begin asset, write chunk, finish asset, abort asset/session. The sink must provide bounded buffering/backpressure and must not expose raw storage keys.
- An incremental SHA-256 interface supplied by the host or a small platform-neutral digest adapter; never collect the entire asset solely to hash it.
- An immutable import result with package document/index metadata, verified asset metadata and opaque staging receipt; no binary map.
- Explicit source/sink ownership, cancellation behavior and cleanup guarantees.
- Separate limits for compressed input, index bytes, each asset, aggregate expanded bytes, entry count, compression ratio and staging quota.

## Security and compatibility rules

- Never extract using archive-provided paths. Accept only the exact package index path and exact asset names derived from stable manifest IDs.
- Never trust ZIP CRC as a replacement for package SHA-256.
- Never publish, activate, overwrite or delete an existing asset during staging.
- Host authorization, tenant/workspace checks, malware scanning, MIME/signature inspection, retention and durable cleanup remain host responsibilities.
- Do not use `ArchiveFile.content` in the streaming path; it materializes the full entry.
- Do not claim bounded memory until a test demonstrates peak buffering is independent of total expanded package size (within configured chunk/window limits).
- Preserve the existing `decode(List<int>)` API and its in-memory preview semantics. Do not change M20 package schema or legacy consumer payloads in this milestone.

## Test and acceptance gates

- Large multi-asset fixture proves assets are delivered to the sink incrementally and no all-assets byte map is constructed.
- Peak-memory/buffer test demonstrates a bounded window as total expanded size grows.
- Preflight rejects truncated EOCD/central directory, duplicate names, local/central mismatch, overlapping ranges, unsupported/encrypted entries, ZIP64, oversized declarations, compression-ratio violations and unexpected entries before asset staging.
- Streaming validation rejects truncated content, CRC failure, exact-length mismatch, SHA-256 mismatch and aggregate-limit overflow.
- Cancellation and injected sink failure abort and clean all partial staging; a subsequent import can retry cleanly.
- Tests cover empty assets, index-first ordering, asset-order independence, duplicate manifest IDs and exact inclusive size boundaries.
- Verify web/mobile/desktop source adapters separately. A file-backed `InputFileStream` API is not automatically a browser-compatible API.
- Dart format, analyze and package tests must run in CI. Until then, implementation remains unverified.

## Explicit non-goals

No new ZIP/package format, filesystem extraction policy, database transaction, tenant authorization implementation, malware scanner, storage provider, automatic activation, ZIP64, or custom compression decoder.
