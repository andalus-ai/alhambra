# Layout archive seekable decoder input (M15f)

**Status:** implementation and tests authored; runtime validation pending.

## Implementation

`LayoutArchiveInputStream` adapts `LayoutArchiveRandomAccessSource` to
`archive: ^4.7.1`'s `InputStream` interface.

- Reads exact source ranges; no full compressed-archive copy is created.
- Supports bounded windows, independent subset cursors, seek, rewind, skip,
  byte reads and bounded bulk reads.
- `viewBytes` returns null because the source abstraction does not expose
  mutable backing storage.
- `close` and `closeSync` are no-ops; the caller retains source ownership.
- `toUint8List` reads the remaining window and therefore materializes it.
  It must not be used on the full archive view.

## Required host sequence

1. Create an immutable, caller-owned `LayoutArchiveRandomAccessSource`.
2. Run `LayoutZipArchiveCodec.preflightSource(source)`.
3. Without changing the source bytes, create `LayoutArchiveInputStream(source)`.
4. Pass it to `ZipDecoder.decodeStream` with `verify: true` and
   `throwOnError: true`.
5. Keep the source alive until all archive entries that reference its subsets
   have been consumed and closed.

## Security and memory boundary

The adapter only bounds compressed-input access. It does not itself guarantee
bounded decompressed output or total decoder memory. Do not call
`toUint8List` on the complete archive. The package index is the only entry
that may be materialized in memory, and only after its declared size passes
the configured index limit. Asset extraction still needs a bounded output
adapter, incremental SHA-256 verification, CRC verification, cancellation and
all-session rollback.

The preflight and decoder must consume the exact same immutable source.
Preflighting one byte sequence and decoding a changed source would invalidate
the ZIP structure guarantees.

## Tests

Tests cover source-backed ZIP decoding, independent bounded subsets, invalid
ranges/seeks and caller-owned source lifecycle. Tests are authored; no Dart
runtime validation is claimed until CI runs.
