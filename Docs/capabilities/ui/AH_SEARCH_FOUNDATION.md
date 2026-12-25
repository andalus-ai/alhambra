# AHSearch foundation contract

Status: **implemented contract types; composite UI implementation follows**

Owner: `packages/alhambra_ui`  
Public import: `package:alhambra_ui/alhambra_ui.dart`

## Purpose

AHSearch is the canonical domain-neutral search experience for Alhambra. It is designed to cover simple keyword search through advanced, multi-condition search while keeping query execution and authoritative state in the consuming host or capability.

The existing `AHSearchField` remains the atomic input. Existing `SearchOverlay`, `SearchResultsView` and `UiSearchResult` remain compatibility/reuse surfaces where their current contracts fit. This work extends those owners rather than introducing another registry or backend.

## Ownership

- `alhambra_ui` owns search presentation primitives, reusable filter controls and backend-neutral query value types.
- The consuming capability owns field definitions, domain labels, field/value validation, permissions, query execution, debounce, cancellation, pagination lifecycle, persistence and result navigation.
- A host adapter translates `AHSearchQuery` into Numou, a remote search provider, a local index or another implementation.
- Search UI visibility is not authorization. The backend/host must enforce access to searchable records and fields.

## Query contract

`AHSearchQuery` carries:

- `text`: optional free-text query.
- `filters`: an `AHSearchFilterGroup` tree.
- `sort`: ordered sort instructions.
- `page` and `pageSize`: one-based page index and requested page size.

A filter group combines direct conditions and nested groups using AND or OR. Nesting permits expressions such as:

```text
status = "open"
AND
(total > 100 OR priority = "high")
```

A condition contains a capability-owned field key, an `AHSearchOperator`, and an optional value (plus a second value for BETWEEN). Supported operators are equality/inequality, text matching, ordering comparisons, list membership, empty checks and range comparison.

The contract deliberately does not prescribe field types, a query serialization format, backend semantics or supported operator subsets. The host must validate the field key, value type, operator support, tenant/scope and authorization before execution. Never pass an untrusted field name directly into a database or provider query.

## Compatibility and extension rules

- Keep simple mode lightweight; advanced filter UI is opt-in.
- Preserve `AHSearchField` as the atomic search input and do not replace it with a parallel field implementation.
- Compose existing result and overlay components where appropriate; do not introduce a global search registry.
- Keep capability-specific filter definitions and domain-to-label mapping outside `alhambra_ui`.
- Treat sort order as ordered: earlier entries have higher precedence.
- Pagination is one-based. Backends with cursor pagination adapt at the host boundary; do not encode backend cursors into this UI contract.
- Unknown or unsupported operators must fail validation explicitly; do not silently broaden a query.
- Saved searches and search history require host-owned persistence and privacy/retention policy.

## Current implementation boundary

The first foundation increment adds the immutable query/filter/sort contract and exports it from the package barrel. It does not yet claim that the AHSearch composite UI, filter editor, saved searches, facets or backend adapters are implemented.

## Verification

Run from `packages/alhambra_ui`:

```sh
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test test/search/ah_search_query_test.dart
```

The commands above are the required local validation. Record actual results in the implementation PR; a committed test file is not evidence that the commands have run.
