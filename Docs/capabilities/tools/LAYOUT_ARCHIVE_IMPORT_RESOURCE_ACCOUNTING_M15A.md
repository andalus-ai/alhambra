# Layout archive import resource accounting (M15a)

## Scope

M15a hardens the existing ZIP adapter without introducing another archive
format, package envelope or filesystem extraction path.

## Invariant

The expanded-byte total is:

`UTF8(package index).length + Σ(asset entry expanded byte length)`

Each entry contributes exactly once. The decoder verifies that the materialized
content length equals the ZIP entry's declared size before accepting it.
`maxTotalExpandedBytes` is inclusive: exact equality is valid; exceeding the
limit is rejected.

## Security boundary

The adapter still uses an in-memory ZIP decoder. The compressed input limit is
checked before decoding, but the decoder materializes entries before the
aggregate expanded-byte checks. These checks therefore validate accepted
package size; they are not a complete decompression-bomb defense.

Hosts must quarantine untrusted uploads and inspect them in an isolated worker
or server-side boundary. A future streaming/preflight decoder can strengthen
allocation limits while preserving the package contract.

## Compatibility

- ZIP entry names and the M20 package index remain unchanged.
- SHA-256 remains host-supplied and is checked before an import preview is
  returned.
- No file extraction, persistence, authorization or activation behavior is
  added.
- Existing archive limits retain their meanings; only duplicate accounting is
  corrected.
