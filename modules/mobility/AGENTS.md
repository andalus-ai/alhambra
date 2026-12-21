# Mobility family contributor guidance

These rules apply to `modules/mobility/**` and supplement `modules/AGENTS.md`.

## Ownership

- This directory groups mobility-specific capabilities and product hosts. It is not a single package or mandatory runtime.
- Ride owns lifecycle and cancellation contracts; Dispatch owns matching and assignment.
- Passenger is a host/presentation consumer. Reusable packages must never import `passenger_app`.
- Wallet/stored value is owned by Finance. Reuse `modules/finance/ky_money`; do not add wallet aggregates or ledger state under Mobility.
- Payment methods and provider attempts are not wallet ledger entries. Provider SDKs are optional adapters.
- Reuse shared Identity, Security, Finance, Commerce, Survey/Feedback, Support, Notifications and localization contracts after inspecting their public APIs.

## Extraction and naming

- New independently reusable mobility packages use the `alhambra_mobility_*` package-name family, subject to package inventory and naming collision checks.
- Do not create empty planned directories, one-package-per-screen layouts, or generic `mobility_common` buckets.
- Keep domain/application packages Flutter-independent. Inject repositories, transport, persistence, trusted actor/tenant scope, authorization and device capabilities from the host.
- Keep package dependencies acyclic. Cross-capability workflows are composed by the host through narrow ports/events.
- Keep demo/in-memory adapters explicitly demo-only; they do not prove backend durability or production authorization.

## Safe migration

- Before moving/renaming/deleting source, trace imports/exports, generated files, package manifests, CI path filters, routes/deep links, persisted keys/JSON, ARB ownership and all consumers.
- Preserve app routes, package name, stable identifiers, local storage keys and serialization during organizational moves.
- Keep compatibility facades and migration fixtures until downstream and persisted-data evidence permits retirement.
- Update CI working directories and path filters in the same change as a package move.
- For each extracted package, add a public barrel, README, tests and explicit dependency/version policy.
- Run formatting, analyzer, focused tests, host integration and mobile build checks. Report unavailable SDK checks honestly.

## Core and UI separation

- Mobility domain/application contracts remain pure Dart and must not import Flutter, Riverpod, GoRouter, localization, storage plugins, network clients or provider SDKs.
- Put optional Flutter presentation in a separate UI/presentation package that depends on public core contracts; core must never depend on UI.
- Follow the repository atomic → composite → domain/page composition model. Atomic widgets render one concern; composites assemble atomics for mobility tasks; screens/flows remain in a host or optional presentation contribution.
- Keep ride/dispatch/fare/payment policy and lifecycle transitions in core/application services. Widgets render typed state and emit host-owned intents only.
- Do not move domain-specific ride/payment composites into `alhambra_ui`; shared UI owns only neutral primitives.

