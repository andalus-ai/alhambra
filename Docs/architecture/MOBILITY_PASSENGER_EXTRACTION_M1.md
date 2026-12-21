# Mobility / Passenger consolidation — M1

## Objective

Establish a consistent domain-family location under `modules/` and move the existing Passenger host into it without prematurely extracting or duplicating domain logic.

## Structural change

- Move the complete `modules/passenger/` application tree to `modules/mobility/passenger_app/`.
- Keep the Flutter package name `passenger_app`, app routes, deep-link scheme, local storage keys, model serialization, enum values and Passenger ARB namespace unchanged.
- Update the app's relative path dependency to `packages/alhambra_localization`.
- Update the Passenger CI working directory and the root federated-localization workflow's path filters/working directories.
- Add `modules/mobility/README.md` and `modules/mobility/AGENTS.md`; add the family to `modules/README.md`.
- Add a migration record and link the family guide from the capability documentation.

The relocation is an organizational rename, not a domain extraction. It deliberately changes no Dart import semantics, domain models, route definitions, persistence schema or generated localization behavior.

## Why Passenger is a host, not the capability owner

The existing Passenger tree combines UI, providers, demo repositories, local persistence and platform adapters. Its screens are a useful first host, but cross-product capabilities need canonical ownership elsewhere.

| Concern currently present in Passenger | Canonical family |
|---|---|
| Ride request, booking, cancellation and ride-specific trip lifecycle | Mobility / Ride |
| Driver matching and assignment | Mobility / Dispatch |
| Fare quote/breakdown contracts | Mobility / Fare, after shared pricing consumer audit |
| Driver and vehicle operational data | Mobility, reusing Identity/Profile where possible |
| Wallet/stored value | Finance |
| Exact money primitives | Existing Finance `ky_money` |
| Payment method and payment attempts | Payment capability, distinct from Wallet |
| Auth, person/profile and security | Existing Identity/Security capabilities |
| Promotions and coupons | Existing Commerce/loyalty owner, after source audit |
| Rating and feedback | Existing Survey/Rating capability where semantics match |
| Chat, notifications and support | Existing shared capabilities or host services after source audit |
| GPS/maps/routing | Neutral location contracts plus optional platform/provider adapters |
| Passenger screens and Passenger ARB catalogs | `mobility/passenger_app` host/presentation |

The table assigns intended ownership; it does not claim every candidate package already exposes a compatible API. Verify public contracts and semantics before reuse.

## Naming and package organization

- New reusable Mobility packages should follow `alhambra_mobility_*`, aligned with Alhambra capability package naming. A first Ride package should be named only after the M2 consumer/import/contract audit confirms its boundary.
- Keep existing `ky_*` package names stable during consolidation. Rename only with consumer, import, persistence and release compatibility evidence.
- Do not rename the `passenger_app` Dart package solely because its directory moved. It remains an application host, not a publishable domain package.
- Wallet stays under Finance; do not create `mobility/wallet`.
- Do not create empty directories or packages for Dispatch, Fare, Driver, Vehicle, Location or Navigation until source ownership and independent adoption are established.

## Consumer and CI audit

The path relocation updates the two discovered CI surfaces:
- `modules/mobility/passenger_app/.github/workflows/flutter_ci.yml` working directories.
- `.github/workflows/alhambra-localization.yml` Passenger path filters and working directories.

The Passenger package's only inspected relative path dependency, `alhambra_localization`, is adjusted from two parent traversals to three. Internal relative Dart imports remain valid because the entire source subtree moves together.

No verified backend endpoint is introduced. M17's `RideCancellationGateway` remains a host-injected port; the proposed URL is not treated as deployed API.

## Compatibility and validation

- Keep all 121 tracked Passenger files and their relative layout.
- Preserve app package identity, routes, local persistence keys, serialized fields, stable enum values and generated localization source ownership.
- Run the repository package-architecture workflow and Passenger localization/full-app CI from the new path.
- Validate dependency resolution, localization code generation, analyzer, tests and Android build on CI. Do not claim local Flutter validation where the SDK is unavailable.

## Next milestone

M2 performs a source/consumer audit for Ride and creates the first pure-Dart `alhambra_mobility_ride` capability only after confirming existing owners and compatibility contracts. Wallet extraction/consolidation remains a Finance milestone and must reuse `ky_money`.
