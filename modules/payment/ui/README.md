# Alhambra Payment UI

Optional Flutter presentation package. It depends on Payment Core; Payment Core never depends on Flutter or this package.

## Component levels

- **Atomic:** `PaymentStatusMark` renders one status value with accessible semantics; `PaymentMethodTypeIcon` renders one payment-method category icon.
- **Composite:** `PaymentInstrumentTile` composes tokenized instrument identity and metadata; `PaymentMethodTile` composes saved-method metadata, its atomic category icon, host-localized default marker and caller-owned selection.

These are presentation components only. They do not fetch data, mutate payment attempts, choose a default instrument, authorize transactions or perform provider calls. Hosts own state, actions, localization and responsive page composition.

## Verification

Run `flutter pub get`, `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze` and `flutter test` from this directory.
