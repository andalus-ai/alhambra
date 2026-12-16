# Layout archive seekable preflight source (M15d)

**Status:** implementation step. This milestone moves ZIP structure preflight behind a caller-owned random-access source contract. It does not implement decompression-to-sink or claim that package import is streaming end to end.

## Changes

- Adds `LayoutArchiveRandomAccessSource`, a synchronous bounded random-access contract exposing archive length and exact range reads.
- Adds `LayoutMemoryArchiveSource` for the existing byte-array compatibility path.
- Adds `LayoutZipArchiveCodec.preflightSource`, which applies compressed-size limits before reading source ranges and then runs the M15b ZIP32 preflight against that source.
- Refactors EOCD discovery to read only the final bounded ZIP comment window (at most 65,557 bytes), then reads central/local header fields and names by range.
- Keeps the source caller-owned; preflight does not close it.
- Keeps `decode(List<int>)` and the M20 package schema unchanged. The compatibility decoder still materializes the decoded package and its asset bytes.

## Source contract

Implementations must:
- report a stable compressed length for the duration of preflight;
- return exactly the requested range or throw;
- reject out-of-bounds requests;
- avoid exposing mutable backing storage;
- keep ownership and close semantics with the caller.

A host can implement this contract over a seekable file, memory-mapped object or other random-access source. A browser File/Blob adapter needs its own asynchronous contract; this synchronous interface does not imply browser support.

## Security behavior retained

The preflight still rejects ZIP64/multi-disk archives, encrypted entries, unsupported compression methods, duplicate names, oversized declared entries, excessive aggregate expansion/compression ratio, invalid local-header offsets, local/central name or flag/method mismatches, and overlapping entry data ranges before decompression.

The M15b parser remains intentionally ZIP32-only. Do not bypass preflight when a streaming decoder is introduced.

## Validation

Tests cover successful preflight through a non-memory source implementation, source ownership (no close), in-bounds range access, and compressed-size rejection before any source read. Existing in-memory round-trip and preflight tests remain.

Dart format, analysis and package tests must pass in CI before merge. They were not run locally in this environment.

## Explicit non-goals

No ZIP decompression, asynchronous source, output/staging sink, incremental SHA-256, cancellation, activation or browser adapter. Those belong to the next implementation step after a seekable source can be adapted safely to the pinned `archive` decoder without weakening M15b validation.
