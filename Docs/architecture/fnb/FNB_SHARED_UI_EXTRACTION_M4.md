# F&B shared UI alignment — M4

## Decision

The source audit found that the proposed `FnbStatusPill`, `FnbStatusBadge`,
`FnbMetricChip` and `FnbAttentionBanner` did not add meaningful F&B behavior
beyond existing domain-neutral components in `packages/alhambra_ui`:

- `AHStatusPill` — generic status text and optional icon.
- `AHStatusBadge` — generic icon status marker and tooltip.
- `AHMetricChip` — generic icon-and-label metric/metadata chip.
- `AHInlineNotice` — generic notice surface with title/message/leading/trailing
  and accessibility options.

Therefore M4 does **not** establish `ky_fnb_ui`. A package containing only
renamed or thinly forwarded global controls would create a duplicate API and
unnecessary dependency surface. The package and its manifest/tests have been
removed from this PR.

## Canonical ownership

`packages/alhambra_ui` is the canonical owner of domain-neutral visual
primitives. F&B screens and composites should use the `AH*` public API
directly:

- Use `AHStatusPill` for neutral status labels.
- Use `AHStatusBadge` for neutral icon status markers.
- Use `AHMetricChip` for compact metrics and metadata.
- Use `AHInlineNotice` for generic attention/feedback notices.

F&B retains the semantic mapping from its domain states (for example Kitchen
ticket/station state or Restaurant service state) to labels, colors and icons.
It also retains genuinely domain-specific composites such as ticket cards,
station boards, reservation panels and production workflow panels.

## Compatibility

The historical `FnbStatusPill`, `FnbStatusBadge`, `FnbMetricChip` and
`FnbAttentionBanner` source paths and public barrel exports remain available
inside `ky_fnb_core` as deprecated adapters over the corresponding `AH*`
primitives. They preserve their historical constructor parameters during
migration. New consumers must use `AH*` directly. The `ky_fnb_core` package
therefore depends directly on `alhambra_ui` again; no `ky_fnb_ui` dependency
is introduced.

## Future extraction gate

A capability-specific UI package may be introduced only when its components
add demonstrable domain specialization, such as domain-state mapping,
workflow composition, specialized interaction/accessibility behavior or
capability-owned presentation rules. It must also have traced consumers,
independent test value and a justified release/dependency boundary. Do not
create a package solely for symmetry with `ky_fnb_domain`.

## Reuse and ownership

- `alhambra_ui`: domain-neutral `AH*` atoms and reusable neutral composites.
- F&B capability packages: domain-to-presentation mapping and F&B workflows.
- `ky_fnb_core`: transitional F&B vocabulary and deprecated widget adapters.
- Host: routing, trusted scope, authorization, persistence and runtime
  composition.

## Validation

No local Flutter/Dart executable is available in the authoring environment;
formatter, analyzer and widget tests were not run locally. CI must validate
package resolution and legacy compatibility imports. The two workflows on
PR #808 were queued at the time of this alignment pass; no green result is
claimed.
