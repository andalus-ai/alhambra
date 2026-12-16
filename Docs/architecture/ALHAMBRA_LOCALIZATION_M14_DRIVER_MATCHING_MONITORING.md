# Passenger localization M14 — driver matching and live ride monitoring

## Scope

Move Passenger-owned driver matching and active ride monitoring presentation into the federated English and Indonesian catalogs.

## Migrated presentation

- Matching progress, nearby-driver explanation, cancellation/retry/exit and driver-arrival notification.
- Driver assignment, arrival, pickup and ride lifecycle status labels.
- Pickup, driver and destination map marker labels.
- Driver trip count, ETA, chat/call/share labels.
- Live tracking, progress steps, trip actions, traffic/arrival messages and trip summary action.

## Domain boundary

`RideStatus`, `RideMatchState`, driver identity, vehicle attributes, plate numbers, ETA numeric values and repository stream events remain locale-neutral. Screens map stable enum values to localized copy. User-provided names, vehicle descriptions and plate identifiers are data, not translation keys.

## Catalog contract

English and Indonesian ARB files receive matching keys and placeholder metadata. Numeric values use typed ICU placeholders. Do not place localized status strings in repositories, models, persistence or analytics.

## Validation

Run `flutter gen-l10n`, the ARB validator and isolated localization contract tests. The focused formatter includes the two migrated screens and reusable driver card. Full Passenger analysis remains separately required; do not weaken or suppress existing checks to make this milestone green.
