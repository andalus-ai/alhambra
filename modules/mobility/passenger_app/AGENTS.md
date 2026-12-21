# Passenger module contributor guidance

This file supplements `modules/AGENTS.md` for the standalone Passenger Flutter application.

## Localization

- Passenger-owned static UI strings live in `lib/localization/arb/passenger_*.arb`; the Passenger module owns its key namespace, placeholders, descriptions and locale coverage.
- Run `flutter gen-l10n` from `modules/mobility/passenger_app` after editing ARB resources. Do not hand-edit the generated localization API.
- Register only the Passenger catalog in the Passenger host. A different product profile must not load this catalog unless it includes Passenger.
- Use `PassengerLocalizations.of(context)` for translated presentation strings. Keep domain/provider/service contracts locale-neutral.
- The old `app_strings.dart`, `AppLocale`, `locale_provider.dart` and `WidgetRef.tr(key)` compatibility API has been removed; do not reintroduce it.
- Keep locale preference persistence in `AppSettings.language`, normalized to the supported BCP 47 language code. The host derives `MaterialApp.locale` directly from this setting; do not add a parallel locale provider.
- Add every message to all Passenger ARB locales and validate key parity. Use ICU placeholders/plural/select for dynamic text.
- Keep ride discovery and ride history copy in the `ride*` and `history*` namespaces. Booking confirmation and booking interaction copy use the `booking*` namespace; fare breakdown uses `fare*`. Dynamic ride labels must use typed ICU placeholders; never concatenate translated fragments.
- Catalog expansion is not proof of screen migration: migrate call sites to generated getters in a separate, focused change after `flutter gen-l10n` has regenerated the API.
- Ride discovery, ride history, booking confirmation, booking sheets, promo/payment controls and fare breakdown presentation must obtain strings from `PassengerLocalizations.of(context)`; pass localized values into reusable widgets rather than embedding screen copy in those widgets.
- Keep map marker labels, empty-state copy, search hints, tabs and action labels localized at the screen boundary. Never hand-edit `passenger_localizations.dart`; CI runs `flutter gen-l10n` before analysis and tests.
- Do not infer timezone, currency, measurement, calendar or jurisdiction from the UI locale.
- Test generated delegate loading, locale coverage, fallback behavior and persisted locale migration.

## Validation

Run the focused localization contract from this module directory:

```sh
flutter pub get
flutter gen-l10n
python3 -m unittest discover -s scripts -p 'test_validate_arb_catalogs.py' -v
python3 scripts/validate_arb_catalogs.py
python3 scripts/check_localization_usage.py
dart format --output=none --set-exit-if-changed lib/localization/passenger_localizations.dart lib/screens/booking_flow_screen.dart lib/providers/booking_provider.dart lib/widgets/ride/fare_breakdown_sheet.dart test/localization_test.dart
flutter test test/localization_test.dart --reporter expanded
```

The focused contract does not replace full application checks. Also run `flutter analyze --fatal-infos`, `flutter test --coverage`, and the Android debug build. Do not hide full-app failures by weakening analyzer or test settings. See [Passenger localization validation M8](../../../Docs/architecture/ALHAMBRA_LOCALIZATION_M8_PASSENGER_VALIDATION.md).

## Context-scoped localization

- Passenger presentation code under `lib/screens` and `lib/widgets` must use `PassengerLocalizations.of(context)` and generated getters.
- Add or update English and Indonesian ARB entries together for new Passenger-owned copy, then run `flutter gen-l10n`.
- Driver matching and monitoring screens, driver cards, lifecycle status labels, map marker labels and ETA/trip-progress copy must use generated `PassengerLocalizations` getters. Keep ride status enums, driver identity, vehicle attributes, plate numbers, numeric ETA values and repository events locale-neutral; never store translated labels in state.
- Ride completion and rating presentation must use generated localization getters. Persist rating tags as `FeedbackTag` identifiers, never translated strings; map identifiers to localized labels only in the UI. Keep star values, free-text comments and trip metrics locale-neutral.
- Ride cancellation reasons and initiators must be stable `RideCancellationReason` / `RideCancellationInitiator` identifiers with locale-neutral event codes. Resolve reason labels only in the presentation layer; never store translated labels in provider or repository state.
- Cancellation fee policy must come from an authoritative pricing/backend contract. Do not invent fee amounts, imply a fee waiver, or infer a fee from the UI locale. The current in-memory cancellation record is not a persisted audit record.

## Settings restoration

- `SettingsNotifier` restores asynchronously. Preserve fields edited before restoration completes; merge restored values only into fields that have not been edited locally.
- Keep persistence behind the injectable settings load/save boundary so restore-order behavior can be tested deterministically.
- Do not bypass `LocalStore` from presentation code.


## Capability extraction boundaries

- Treat this app as the first Passenger host/consumer, not the canonical owner of Ride, Wallet, Payment, Fare, Dispatch, Driver, Vehicle, Location, Communication, Safety, Feedback or Support domain logic.
- Before extracting code, follow the repository `modules/AGENTS.md` reuse audit and the [Mobility extraction M0](../../../Docs/architecture/MOBILITY_PASSENGER_EXTRACTION_M0.md) ownership map.
- Wallet/stored value belongs to the Finance capability family and must build on `modules/finance/ky_money`; never create a Passenger-owned wallet package or a second Money type.
- Keep payment methods separate from wallet ledger/balance state. Provider SDKs belong in optional host adapters, not domain packages.
- Ride lifecycle and cancellation belong to Mobility/Ride. Keep `RideCancellationGateway` host-injected until a real backend contract is verified; the proposed M17 route is not a deployed endpoint.
- Keep device location and map/navigation SDKs in optional adapters. Domain contracts must not import Google Maps, Geolocator, Dio, Firebase, Flutter or Riverpod.
- Preserve routes, deep links, local storage keys, JSON schemas, stable enum codes and Passenger ARB ownership during additive migration. Do not move/delete source until all consumers and persisted payloads have been traced.
- Keep demo/in-memory repositories explicitly demo-only. Do not describe local wallet persistence or in-memory ride matching as authoritative or production durable.

## Payment and UI dependency boundaries

- Passenger is a host/presentation consumer, not the owner of Payment domain contracts or provider lifecycle policy.
- Reuse `modules/payment/core` for saved payment-method metadata/repository ports, provider-neutral instruments, attempts, lifecycle policy and gateway ports. Passenger implements host-owned adapters; never fork these domain contracts.
- Keep Flutter widgets and screen composition in Passenger or an optional Payment UI package. Never move Payment Core logic into widgets, Riverpod notifiers or repositories.
- Passenger owns composition: it injects gateway implementations, state orchestration, localization, routing and trusted application context. Payment Core must not import Passenger.
- Keep payment-method persistence in a dedicated `PaymentMethodRepository` adapter, not in `WalletRepository`. Read the legacy `wallet_payment_methods` key for compatibility; write the versioned `passenger_payment_methods_v1` schema and retain the legacy key for rollback.
- Do not collect full card numbers or CVV in Passenger demo flows. Until a provider-hosted tokenization flow is injected, allow only non-sensitive display metadata such as last four digits and clearly label it demo-only.
- Use `alhambra_payment_ui` atomic/composite components for Payment presentation where appropriate. Do not duplicate payment-type icon mappings or domain-specific composite UI inside Passenger screens.
- Do not add `flutter_stripe` or another provider SDK directly to Passenger. Select the matching optional adapter package and inject a trusted backend implementation from the product host.
- Atomic components have one visual responsibility; composites assemble atomics into domain-aware UI. Use `alhambra_payment_ui` only when the product selects Payment UI; do not make it a dependency of Payment Core.
- Do not collect or persist raw card number/CVV in app models or preferences. Use a trusted provider tokenization flow and opaque references supplied by the backend.

