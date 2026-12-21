# F&B pure-Dart domain extraction — M3

## Delivered slice

Create `modules/fnb/ky_fnb_domain` as the first canonical, Flutter-free shared
F&B domain package. The initial slice is deliberately narrow:
`FnbDietaryTag`, a descriptive vocabulary used across menu presentation and
recipe workflows.

The canonical enum implementation now lives in
`ky_fnb_domain/lib/src/models/dietary_tag.dart`. The old
`ky_fnb_core/lib/src/models/dietary_tag.dart` path is a forwarding export,
and `ky_fnb_core` exports the legacy model through its existing public barrel.
The core manifest depends on the new package. There is one implementation,
not a copied compatibility duplicate.

## Why this slice

- The enum has no Flutter, Alhambra UI, storage, network, provider or app-shell
  imports.
- Its documented role is shared by menu and recipe workflows.
- It does not own product identity, ingredient master data, inventory or
  certification evidence.
- Its public name, enum cases, labels and `isAllergen` behavior are retained.

This extraction does not establish that the other `ky_fnb_core` models belong
in shared domain. Service context/alerts, attention signals, station models,
menu/recipe read models and presentation helpers require separate ownership
and consumer evidence.

## Safety semantics

`FnbDietaryTag` is a compact descriptive label set, not a complete regulated
allergen catalogue or food-safety assessment. The current two allergen-like
values do not imply completeness. `halalFriendly` is display metadata, not
certification. Hosts must retain authoritative ingredient declarations,
cross-contamination controls and certification evidence in their canonical
systems.

## Dependency graph

```text
ky_fnb_domain
  └── Dart SDK only

ky_fnb_core (compatibility facade)
  ├── ky_fnb_domain
  ├── Flutter
  └── alhambra_ui
```

The new package must never depend on `ky_fnb_core`, Flutter, UI, storage,
network or application-shell packages.

## Compatibility and migration

- Preserve `package:ky_fnb_core/ky_fnb_core.dart` and the existing
  `FnbDietaryTag` name/cases/behavior.
- Keep the former internal source path as a forwarding export.
- New pure-Dart consumers should import `package:ky_fnb_domain/ky_fnb_domain.dart`.
- Do not migrate existing consumers in this PR; consumer cutover is a separate
  measured step after downstream reachability is established.
- Do not remove the compatibility facade until an explicit breaking-change
  window and downstream consumer inventory are approved.

## Validation

Added pure-Dart tests for stable labels, the explicitly modelled allergen
classification and enum cardinality. The package boundary is structurally
pure Dart: its manifest declares only the Dart SDK and the `test` dev
dependency. Flutter/Dart commands were not run in the authoring environment;
CI is required to validate package resolution, formatting, analysis and tests.

## Reuse and ownership

Menu and Recipe/Production may reuse this shared vocabulary; neither gets a
second dietary-tag enum. Commerce remains owner of Product/Catalog identity,
Inventory of ingredients and stock, and host adapters of authoritative
supplier/food-safety/certification evidence. F&B domain provides labels only.
