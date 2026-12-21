# Passenger / Mobility capability extraction — M0

## Decision

Extract the current `modules/passenger` application incrementally into independently reusable capability packages. Do not rename or delete the existing app in the first milestone. It remains the compatibility host and the first consumer while package ownership, persisted formats and route/provider consumers are migrated.

**Mobility is a capability family and composition boundary, not a new monolithic domain package.** A product may select Ride without Wallet, Wallet without Mobility, or compose several capabilities. Passenger is one presentation/host profile over those capabilities.

The extraction must reuse Alhambra's existing plugin API/runtime, package architecture checks, identity, localization, exact-money and persistence contracts. It must not create a second plugin manager, service locator, identity system, payment stack or generic "mobility common" package.

## Repository evidence and current status

The source audit at M0 found:

- `modules/passenger` is a standalone Flutter app (`passenger_app`), not a reusable package. It currently combines screens, Riverpod providers, demo repositories, models, platform adapters, routing, localization and host composition.
- Ride-related source includes booking, ride options, driver matching, monitoring, cancellation, trip history/completion, rating and fare presentation.
- Wallet/payment source is currently coupled in `wallet_model.dart`, `wallet_repository.dart` and `wallet_provider.dart`. Its balance and transaction amounts use `double`, and its `InMemoryWalletRepository` persists demo state locally. This is not an authoritative wallet ledger or production payment implementation.
- The passenger wallet model also contains saved payment-method presentation records. These are not wallet ledger records and must not become the same aggregate.
- `modules/finance/ky_money` is the existing exact-money primitive owner. `modules/finance/AGENTS.md` already assigns wallets/stored value to Finance and provider execution to host/adapters. Do not create a second Money type or make Passenger the wallet owner.
- `modules/finance/ewallet` is a legacy source folder with no demonstrated reusable domain package contract. It is a migration candidate, not proof of a production wallet capability.
- `packages/alhambra_identity` exists. Passenger's auth/profile/address models must be checked against its public contracts before any identity extraction.
- Location/GPS and maps currently mix neutral location data with geolocator and Google Maps platform integrations. Keep device/map SDKs in optional adapters.
- Existing Passenger localization catalogs are module-owned. Keep locale-neutral domain contracts and move catalogs with their presentation owner only when UI packages are extracted.

This is a source-level inventory, not proof that every listed feature is production-ready. In particular, the current in-memory ride matching and wallet repositories must remain explicitly demo/local implementations until backed by verified remote or durable contracts.

## Target capability map

| Capability family | Canonical responsibility | Reuse boundary / placement |
|---|---|---|
| Ride | Ride request, booking lifecycle, cancellation, ride state and ride-specific history facts | Mobility capability; Flutter-independent domain contracts first |
| Fare / Pricing | Fare estimate, quote, breakdown, expiry and price-policy references | Separate only where more than one consumer needs the same pricing contract; never make Ride own general pricing |
| Dispatch / Matching | Driver/vehicle discovery, offers, assignment and matching state | Mobility capability; host-injected dispatch port |
| Trip execution | Active ride progress, stops, arrival/completion and trip events | Initially part of Ride lifecycle; split only if a second non-ride consumer proves identical semantics |
| Driver | Driver profile, availability and driver operational facts | Reuse Identity/Profile where applicable; mobility-specific availability remains separate |
| Vehicle | Vehicle profile, class, capacity and eligibility | Mobility capability; do not place in Passenger presentation |
| Wallet | Stored-value account view, wallet commands, balance/transaction read models and wallet policy contracts | Finance owns it; build on `ky_money`; never depend on Passenger or Ride |
| Payment | Payment intent/attempt/status and method-selection contracts | Separate from Wallet; provider SDKs and payment execution are optional host adapters |
| Location | Coordinates, place/address references and location value contracts | Neutral location contracts; no map/GPS SDK dependency in domain |
| Maps / Navigation | Map rendering, geocoding, route calculation and turn-by-turn integration | Optional provider/platform adapters behind injected ports |
| Communication | Chat/conversation and message contracts | Reuse shared communication capability if present; ride chat is a consumer |
| Safety | Emergency/SOS commands, trusted contacts and safety workflows | Explicit safety capability; authenticated host ports, no UI-only authorization |
| Promotions / Rewards | Campaign eligibility, coupon/reward facts and redemption contracts | Commerce/loyalty ownership must be checked before extraction; do not make Ride own it |
| Rating / Feedback | Rating and feedback submission contracts | Reusable feedback capability; Ride supplies source context |
| Notifications | Notification preferences and delivery integration | Host service/adapter; Passenger owns only its presentation |
| Support | Support cases and help content | Reuse shared Support capability if present; no ride-specific duplicate case model |
| Passenger experience | Passenger screens, navigation composition, Passenger ARB catalog and mobile UX | Presentation/vertical host; consumes capability APIs and owns no cross-product domain truth |

Do not create one package for every screen or table row. A package is justified by independent adoption, coherent ownership, a stable public contract, an acyclic dependency graph and tests proving it can be consumed without the Passenger app.

## Dependency direction

```text
Passenger app / other product hosts
  ├── Passenger presentation (optional UI)
  ├── Ride capability
  │     ├── Fare / Dispatch ports
  │     ├── Driver / Vehicle contracts
  │     └── Location contracts
  ├── Finance Wallet capability
  │     └── ky_money
  ├── Payment capability + optional provider adapters
  ├── Communication / Safety / Feedback / Support capabilities
  └── host-owned identity, auth context, routing, localization composition,
      persistence, transport, telemetry and platform configuration
```

- Domain packages must not import Flutter, Riverpod, GoRouter, Passenger screens, Dio, Firebase, Google Maps, Geolocator, Stripe or storage SDKs.
- Capability packages expose immutable DTOs, typed commands/results, repository ports and stable identifiers. Host adapters implement transport, persistence and device/provider integration.
- The authenticated host supplies trusted actor and tenant context. A caller-provided actor/tenant ID is never authorization evidence.
- Wallet must not depend on Ride. Ride may request a payment operation through a payment port; it must not mutate wallet balances or ledger records directly.
- Payment method selection is not a wallet ledger. A wallet balance is not a payment method. A provider callback is not a ledger posting.
- Fare quotes are authoritative only when supplied by a trusted pricing service and validated at commit. Do not infer pricing or currency from locale.
- Preserve stable IDs, enum wire codes, JSON keys, local storage keys, deep links, provider behavior and ARB namespaces through an additive migration. Do not move or delete legacy files until consumers and persisted data have been traced.

## Extraction sequence

| Milestone | Scope | Exit criteria |
|---|---|---|
| M0 | This inventory, ownership map and migration guardrails | Reviewable source map; no source moves |
| M1 | Ride domain contracts: ride request, ride identity/status, cancellation and lifecycle invariants | Pure-Dart package tests; compatibility adapters for current Passenger models |
| M2 | Ride application ports/use cases and repository contract | No Flutter/provider/transport dependency; in-memory demo adapter remains explicitly named |
| M3 | Finance Wallet domain contract and read/command ports over `ky_money` | Exact money; no double arithmetic; wallet separated from payment methods; replay/idempotency and scope semantics specified |
| M4 | Payment capability contracts and optional provider adapters | Provider SDKs isolated; no Stripe SDK in domain; no duplicate wallet state |
| M5 | Fare, dispatch, driver, vehicle and location contract extraction | Clear owner per contract; injected integration ports; no cyclic dependencies |
| M6 | Trip execution, communication, safety, feedback, notification and support reuse | Existing shared owners reused; independent packages only where justified |
| M7 | Passenger presentation and host migration | Passenger UI consumes public capability APIs; app remains runnable during migration |
| M8 | Compatibility retirement and product composition verification | No legacy domain duplicates; dependency graph and tests prove Ride-only, Wallet-only and composed profiles |

Milestones may be reordered only when dependency evidence supports it. Do not combine all extraction into a destructive file move.

## Immediate migration constraints

1. Keep `modules/passenger` as the working app until replacement composition is tested on mobile and then desktop/web.
2. Do not publish `passenger_app` as a reusable domain package.
3. Do not copy the existing wallet `double`-based state into a new package. Trace the UI/storage consumers, then migrate new authoritative contracts to exact Money and versioned serialization.
4. Keep existing `wallet_state` and `wallet_payment_methods` local keys readable until a versioned migration and rollback tests exist. They are demo persistence, not a production ledger.
5. Keep `RideCancellationGateway` as a host-injected port. The M17 proposed route is not a verified backend endpoint; no HTTP adapter may be invented from that proposal.
6. Preserve Passenger's generated localization ownership while screens remain in Passenger. Extract catalog namespaces with the UI owner, not into domain packages.
7. Run package architecture checks, formatter, analyzer, focused tests and host integration tests for every extracted package. Report unavailable SDK checks honestly.

## M0 acceptance

- Current source and reuse candidates are documented.
- Wallet is assigned to Finance, Ride to Mobility, and Passenger to presentation/host composition.
- Payment, wallet, pricing, trip execution and location have distinct boundaries.
- No source files, routes, persistence keys or generated catalogs are moved in M0.
- The next implementation milestone starts with a narrow public domain contract and compatibility tests, not a bulk directory relocation.
