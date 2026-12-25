# alhambra_ui

The canonical Flutter presentation foundation for Alhambra. It provides
domain-neutral design tokens, layouts, application shells, reusable components,
presentation state, search/workspace presentation contracts and UI composition
surfaces.

## Ownership

- Owns visual rendering, responsive layout, theme adaptation, accessibility
  semantics and reusable presentation patterns.
- Accepts immutable presentation data and caller-owned callbacks.
- Does not own domain models or state machines, data fetching, persistence,
  authorization decisions, tenant scope, routing policy, plugin lifecycle,
  service location or business workflows.
- Must not depend on vertical packages. Applications and capabilities adapt
  domain state to presentation inputs at their own boundary.

## Public API

Import package:alhambra_ui/alhambra_ui.dart. The public barrel exports
theme/tokens, layouts, dashboard presentation models, navigation and routing
presentation, Home/Admin/App shells, UI states, authorization presentation,
workspace presentation, feedback, search, shared components, app configuration
and A2UI surfaces.

Canonical short-prefix shared primitives include AHStatusBadge, AHStatusPill,
AHMetricChip, AHTextFormField and AHSearchField. The AHSearch query contract
includes AHSearchQuery, AHSearchFilterGroup, AHSearchCondition, AHSearchSort
and their operator/direction enums. Deprecated long-prefix status/metric names
and older search/form APIs remain exported for source compatibility; do not
introduce new consumers on deprecated names. Consult the package AGENTS.md
before adding or migrating components.

## Component placement

Follow the repository's canonical
[atomic/composite/domain-specific composition model](../../Docs/architecture/UI_COMPONENT_COMPOSITION_MODEL_M0.md):

1. **Atomic:** neutral visual building blocks such as AHStatusPill and AHSearchField.
2. **Composite:** a domain-neutral presentation pattern built from atomics;
   promote it into this package only with evidence of reuse by multiple
   independent capabilities.
3. **Domain-specific:** capability-owned mapping of domain states, policy,
   terminology and workflows onto shared presentation primitives.

This is an ownership model, not a requirement to create a folder or package for
each layer. A one-capability composition stays with that capability. Never add
a vertical wrapper solely to rename or forward a canonical AH* primitive.

## Search

AHSearch composes the existing AHSearchField for simple and advanced
search. Its backend-neutral query/filter/sort contract and expandable
host-provided filter slot are implemented. A built-in generic filter editor,
saved searches, facets and backend adapters remain subsequent increments. See the
[AHSearch foundation contract](../../Docs/capabilities/ui/AH_SEARCH_FOUNDATION.md).

## Dependencies and platform scope

The manifest declares Flutter and alhambra_core as runtime dependencies. The
package is Flutter presentation code; the current manifest's Flutter
constraint is >=3.0.0. No vertical capability dependency is declared.

The repository's Flutter SDK compatibility policy and CI are authoritative
for supported SDK versions. A manifest lower bound is not evidence that every
platform or current Flutter release has been verified.

## Verification

The package contains widget tests for shared components, status primitives,
Home/Admin shells, dashboard composition, search/form controls and navigation
presentation. Run from this directory:

    dart format --output=none --set-exit-if-changed .
    flutter analyze
    flutter test

Test-file presence documents intended coverage only. Record actual CI/device
results separately; do not infer native, desktop or web verification from
widget tests alone.

## Related contracts

- [UI package boundaries](../../Docs/ALHAMBRA_UI_PACKAGE_BOUNDARIES.md)
- [UI capability map](../../Docs/capabilities/ui/README.md)
- [Package component rules](AGENTS.md)
