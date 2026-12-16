# Layout Builder M36 — Enforce Explicit Composite Part Identity

## Finding

M35 introduced stable composite part IDs and correctly required them in
published catalog snapshots and schema v2 decoding. Two implicit fallback
paths nevertheless remained:

- `LayoutShapeAssetCodec.encode` generated deterministic IDs from current
  array positions for definitions that had no IDs.
- `LayoutCompositeShapeEditing._copy` silently normalized missing IDs from
  the current part positions during transforms.

These paths could make newly authored parts appear stable without a
host-generated identity and could assign identity as a side effect of editing
or serialization.

## Changes

- Schema v2 encoding now rejects composite definitions containing a part
  without a stable ID.
- Composite editor transforms reject unnormalized definitions instead of
  synthesizing positional IDs.
- Legacy schema v1 decoding remains the sole automatic compatibility
  migration path and continues assigning deterministic IDs from original
  serialized order.
- Hosts explicitly normalize legacy in-memory definitions through
  `withStablePartIds`, using a host-appropriate ID factory.
- Duplicate and paste APIs continue requiring caller-supplied IDs.
- Tests cover rejection of implicit ID creation and successful explicit
  normalization.

## Ownership

The host generates UUID/ULID-style IDs for newly authored parts and owns
version allocation, persistence, authorization, tenant scope, undo/redo and
audit. Shared shape packages preserve and validate identity; they do not
generate distributed IDs.

## Compatibility

Existing schema v1 payloads remain readable. Decoding performs the documented
deterministic migration in memory. Re-encoding that decoded definition writes
schema v2 with those migrated IDs. Unnormalized newly constructed definitions
must be explicitly normalized before editing or encoding.

## Validation status

Tests have been added but must be executed in the owning Flutter/Dart
workspace. No local formatter, analyzer or test execution is claimed.
