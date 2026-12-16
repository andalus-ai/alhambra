# Passenger localization M13 — booking interaction and validation copy

## Scope

Complete the remaining static and dynamic presentation copy within the Passenger booking confirmation flow. Keep booking state and validation contracts independent of locale.

## Migrated presentation

- Schedule, rider, corporate, rental, airport and intercity information banners use generated ICU messages.
- Rider, corporate, airport, intercity and rental bottom sheets use Passenger-owned labels and hints.
- Promo entry/apply controls and payment method labels are localized.
- Booking validation provider now exposes stable `BookingValidationCode` values instead of English presentation labels. The screen maps those codes to localized strings.
- Schedule time uses Flutter `MaterialLocalizations` for locale-aware time presentation.

## Domain boundary

`BookingNotifier`, booking request values, payment identifiers, validation codes and analytics remain locale-neutral. The provider no longer emits UI copy. Dynamic user-entered names, project codes, flight numbers and city names are interpolated as ICU arguments without translating the data itself.

## Catalog contract

English and Indonesian catalogs receive matching `booking*` keys. Runtime values use typed ICU placeholders; rental hours use plural messages. Do not concatenate translated fragments or store translated display labels as booking identifiers.

## CI and known baseline

The focused localization job validates ARB key/placeholder parity, generated localization usage, formatting and isolated tests. M12 CI evidence showed:

- Both Passenger ARB validator unit tests and real-catalog validation passed (96 messages per locale).
- Generated localization API and compatibility guard passed.
- Focused Dart formatting failed because four localization-owned Dart files needed formatting.
- Full Passenger analysis remains blocked by pre-existing application-tree errors, including unresolved `AppColors` imports and missing `core/constants/app_colors.dart` references (579 reported issues).
- Shared localization package formatting failed on existing drift in `locale_resolver.dart`.

This milestone does not suppress those checks or claim Flutter analyzer/test success. The format drift is retained as a visible follow-up until formatter output is applied and verified.
