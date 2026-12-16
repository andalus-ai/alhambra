# ZIP central-directory preflight (M15b)

The ZIP adapter performs a bounded ZIP32 metadata pass before invoking the
existing archive decoder. It locates EOCD, validates single-disk directory
bounds, inspects each central entry, enforces count/declared-size/ratio limits,
and cross-checks local headers and compressed-data ranges.

ZIP64 and multi-disk archives are rejected explicitly. Only stored and DEFLATE
methods are accepted. Encrypted entries, duplicate names, malformed headers,
local/central mismatches and overlapping data ranges are rejected.

Declared expanded bytes are checked before inflation. The existing decoder
still materializes accepted entries in memory; this is not streaming and does
not replace host quarantine or isolated worker execution.

The M20 package index, asset entry naming and portable package API are
unchanged. ZIP32 archives produced by the existing encoder remain supported.
