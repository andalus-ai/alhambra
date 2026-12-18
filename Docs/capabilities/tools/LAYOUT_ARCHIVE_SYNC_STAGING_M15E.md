# Layout archive bounded synchronous staging (M15e)

**Status:** dependency/API boundary decision. This milestone does not claim a completed streaming importer or add a public extraction API.

## Verified dependency boundary

The pinned `archive: ^4.7.1` dependency exposes:

- `ZipDecoder.decodeStream(InputStream)`, including checksum verification and error propagation options.
- `ArchiveFile.writeContent(OutputStream)`, which can decompress directly into an output stream rather than requiring `ArchiveFile.content`/ `readBytes()`.
- `ArchiveFile.closeSync()` / `close()` and `clear()` for entry-content lifecycle management.

The important limitation is that `archive.OutputStream.writeBytes` and `ArchiveFile.writeContent` are synchronous. A host sink cannot return a `Future` from a write and make the decoder await it. Therefore this API does not provide asynchronous backpressure for browser storage, network uploads or cloud object storage.

## M15e decision

The first safe extraction implementation must be a **bounded synchronous staging path**:

1. Run `LayoutZipArchiveCodec.preflightSource` against the exact immutable source that will be decoded. Do not copy the archive into an unbounded buffer or preflight a different byte sequence.
2. Adapt the same seekable source to the archive package's `InputStream` contract. The adapter must support bounded random reads, seeking, subsets, EOF and close semantics without taking ownership of the host source.
3. Decode with checksum verification and damaged-data exceptions enabled.
4. Validate the archive entry set and read only the bounded package index into memory. Parse the manifest before staging binary assets.
5. For each manifest asset, stream decompressed chunks through a bounded `OutputStream` adapter. The adapter must enforce declared per-asset and aggregate lengths before forwarding each chunk and update a host-supplied incremental SHA-256 hasher.
6. Mark an asset staged only after output completion, exact length verification and digest equality. Do not expose partially verified bytes or receipts.
7. On any failure, synchronously abort the current sink and roll back every earlier staged asset for the import session. Close archive entry handles and decoder resources according to the verified dependency lifecycle; do not close a caller-owned source.
8. Return only validated package metadata and opaque staging receipts. Activation remains a separate host-owned transaction.

The synchronous sink is suitable only where writes can complete synchronously (for example, a bounded worker/isolate-backed local staging implementation). The implementation must not block the Flutter UI isolate.

## Explicit non-goals and safeguards

- Do not use `ArchiveFile.content`, `readBytes()` or `getContent().toUint8List()` for binary asset entries.
- Do not create an all-assets `Map<String, List<int>>`.
- Do not weaken M15b ZIP32 preflight, entry-name matching, duplicate rejection, declared size limits, compression-ratio limits or checksum verification.
- Do not imply that a synchronous output adapter supports async backpressure.
- Do not claim bounded memory solely because `writeContent` exists. Measure peak buffering and verify that archive entry handles do not retain decompressed content after each asset is staged.
- Do not use `InputFileStream` as a cross-platform source abstraction: it is a `dart:io` implementation and is not available to browser targets.
- Keep the existing `decode(List<int>)` and `LayoutPortablePackage` compatibility API unchanged.
- Keep credentials, filesystem paths, signed URLs, tenant identifiers and binary payloads out of portable package metadata and staging receipts.

## Required contracts for the implementation PR

- A host-provided incremental SHA-256 interface; the existing whole-buffer digest callback is not suitable for large assets.
- A synchronous staging session with begin/write/finish/abort semantics and explicit rollback of all staged assets.
- A bounded archive output adapter that checks each chunk before forwarding it and never buffers more than a small fixed chunk.
- A seekable-source-backed archive input adapter with exact source ownership and close semantics.
- Exact manifest-to-entry membership validation, index size limits, asset count limits, per-asset and aggregate expanded limits, compression ratio enforcement, checksum verification, cancellation checkpoints between entries, and cleanup tests.
- Tests for corrupt/truncated data, wrong CRC, wrong SHA-256, wrong declared length, quota overflow on a later chunk, sink failure, rollback after a previously staged asset, duplicate/unexpected entries, and a large asset whose staging memory remains bounded.
- CI format, analyze and tests must run in the owning package before merge. If CI cannot run, report the PR as unverified.

## Follow-up: asynchronous storage adapters

A separate milestone is required for asynchronous sinks. It must either introduce a reviewed async decompression/output abstraction or select a dependency/API that supports awaited chunk writes while preserving the same preflight and integrity guarantees. Do not wrap synchronous `writeContent` in an async-looking facade; that would not create backpressure.

## References

- `archive: 4.7.1` API: `ZipDecoder.decodeStream`, `ArchiveFile.writeContent`, `ArchiveFile.closeSync`.
- `LayoutZipArchiveCodec.preflightSource` and `LayoutArchiveRandomAccessSource` from M15d.
- M15c streaming import decision and M15d seekable preflight capability documents.
