# ky_fnb_ui

Reusable Flutter presentation components for independently selectable F&B
capabilities.

## Public API

- `FnbStatusPill`: atomic text status indicator.
- `FnbStatusBadge`: atomic icon status indicator with optional tooltip.
- `FnbMetricChip`: atomic compact metric indicator, including outlined style.
- `FnbAttentionBanner`: small composite notice for an F&B operational message.

## Dependency boundary

This package depends on Flutter and `alhambra_ui`. It does not depend on
`ky_fnb_core`, Restaurant, Kitchen, Production, persistence, networking,
routing, state management or host services.

Generic design-system primitives remain canonical in `alhambra_ui`. These
F&B components provide a narrow F&B-facing API and do not duplicate generic
primitive implementations. Components accept presentation values from their
caller; they do not decide authorization, fetch data, own domain state or
perform workflow commands.

## Atomic and composite rule

Atomic components (`FnbStatusPill`, `FnbStatusBadge`, `FnbMetricChip`)
have narrow typed APIs and render one presentation concern. The composite
`FnbAttentionBanner` composes the shared Alhambra inline notice with F&B
message defaults. Domain-specific panels such as reservation, floor, station,
ticket and recipe-production workflows remain with their owning capabilities.

## Compatibility

The former `ky_fnb_core` widget paths and public barrel remain as forwarding
exports for migration. New UI consumers should depend on `ky_fnb_ui` directly.
Pure-Dart consumers should depend on `ky_fnb_domain`, not this package.

## Validation

Run formatter, analyzer and widget tests for this package, then run
`ky_fnb_core`, Restaurant and Kitchen consumer tests in the workspace.
Package tests alone do not establish host integration or plugin lifecycle
readiness.
