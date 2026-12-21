# UI Component Composition Model

## Purpose

Alhambra uses a layered component model so shared primitives remain broadly reusable while capabilities can provide richer, domain-relevant experiences without leaking domain policy into the shared UI package.

The layers are **atomic → composite → domain-specific**. They are conceptual ownership boundaries, not a requirement to create a package or folder for every layer.

## 1. Atomic components

Atomic components are the smallest reusable presentation building blocks. Examples include:

- `AHStatusPill`, `AHStatusBadge`
- `AHMetricChip`
- `AHSectionSurface`
- `AHTextFormField`
- `EmptyState`

An atomic component may own visual behavior such as padding, typography, icon placement, semantics, focus, constraints, animation and theme adaptation.

It must not own domain meaning. For example, `AHStatusPill` receives a label, semantic visual role/color and optional icon; it does not know what an invoice, journal posting, kitchen ticket or project milestone is.

## 2. Composite components

Composite components combine atomic components into a reusable presentation pattern for a recognizable interaction or information structure. Examples may include:

- `AHFormFieldStatus`: field label, validation/help text and an inline status presentation.
- `AHReportStatus`: report/review status presentation with label, supporting description and optional metadata.
- `AHRecordSummary`: title, metadata, status and caller-supplied trailing actions.
- `AHMetricGroup`: a responsive group of metric primitives with shared layout and accessibility grouping.

A composite component can own layout, presentation defaults, interaction composition and accessibility relationships. It should accept immutable presentation data and caller-owned callbacks/actions.

A composite belongs in `alhambra_ui` only when its semantics are domain-neutral and there is evidence of reuse across capabilities. If the composition is only useful to one capability, keep it with that capability and compose shared atomics.

Composite examples above are design patterns, not claims that these APIs already exist. Do not create speculative abstractions without real consumers.

## 3. Domain-specific components

Domain components translate domain state and workflow context into presentation. They belong to the capability that owns that domain, for example:

- Accounting: `AccountingPostingStatus`, `FinancialReportReleaseStatus`.
- Billing: `InvoiceLifecycleStatus`.
- F&B: `KitchenTicketStatus`.
- Project: `ProjectMilestoneStatus`.

A domain component maps domain enums/state to approved labels, icons, semantic colors, supporting text and allowed actions, then composes shared atomic/composite components.

Domain components must not move domain rules into `alhambra_ui`. They must not treat a visible action as authorization; the application/domain boundary still validates permissions and state transitions.

## Ownership and dependency direction

```text
Capability domain state and policy
          |
          v
Capability-owned domain component
          |
          v
Shared composite component (only if domain-neutral and reused)
          |
          v
Shared atomic component
          |
          v
Theme / tokens / Flutter primitives
```

The dependency direction is inward toward shared presentation primitives. `alhambra_ui` must never import Finance, Billing, F&B, Project, Commerce or other vertical packages.

## Placement decision

Use these questions before adding a component:

1. Is it only a visual primitive? Put it in `alhambra_ui` as atomic.
2. Does it combine primitives into a domain-neutral pattern with multiple real consumers? Consider a shared composite in `alhambra_ui`.
3. Does it map a capability's states, policy, terminology or workflow? Keep it in that capability.
4. Is it only used once and has no stable reusable contract? Keep it local; do not prematurely generalize.
5. Does it need data fetching, authorization, persistence, routing or business decisions? Keep those concerns in the application/host/domain layer and inject presentation data/actions.

## API and quality rules

- Prefer explicit immutable presentation inputs over domain model dependencies.
- Use semantic theme roles rather than embedding vertical-specific status palettes in shared UI.
- Keep callback execution caller-owned; do not hide navigation, persistence or mutations inside generic visual components.
- Preserve accessible names, semantics, keyboard/focus behavior, text scaling, RTL, localization and responsive constraints.
- Support light and dark themes.
- Avoid boolean-heavy APIs that combine unrelated variants. Prefer named constructors or small typed presentation options where they materially clarify intent.
- Test atomic visual invariants independently; test composite layout and semantic relationships; test domain mapping in the owning capability.
- Do not add a generic component registry or another plugin/composition runtime.

## Finance application

Finance can own composites such as a report review status row or posting approval summary when those patterns encode Finance terminology or workflow. They should use `AHStatusPill` and other shared primitives rather than duplicating their rendering.

For example, `FinancialReportReleaseStatus` may map the Finance release state to a localized label, theme semantic role, icon and supporting text. `AHStatusPill` remains unaware of report release states.

## Migration strategy

Migrate bottom-up and incrementally:

1. Validate atomic primitives and their public API.
2. Inventory real consumers and their constructor semantics.
3. Add or reuse a shared composite only when at least two independent capability consumers need the same domain-neutral pattern.
4. Keep one-capability compositions local to the owning capability.
5. Replace legacy widgets in small batches, preserving behavior and compatibility exports until consumer migration is verified.

This model does not imply that every old `App*` widget must become a shared composite. Some are obsolete, some are capability-owned, and some may remain host-only.
