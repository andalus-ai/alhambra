# ky_fnb_domain

Pure-Dart, framework-independent vocabulary shared by independently selectable
F&B capabilities.

## Current public API

- `FnbDietaryTag`: a compact dietary/service label vocabulary shared by menu
  presentation and recipe workflows.

This enum is descriptive metadata, not a regulated allergen catalogue, food
safety assessment, ingredient declaration, halal certification, or substitute
for canonical product/ingredient data. In particular, `halalFriendly` is a
display label and must not be treated as certification evidence.

## Dependency boundary

This package has no Flutter, Alhambra UI, storage, network, or application-shell
dependency. Keep capability-specific reservation, venue, station, ticket,
menu/product master, recipe/production, and persistence behavior in their
canonical owners.

New shared domain consumers should depend on this package directly. The
existing `ky_fnb_core` package forwards the legacy API during migration.
