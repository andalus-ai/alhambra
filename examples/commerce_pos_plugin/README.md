# Commerce POS Plugin

A compiled Alhambra plugin boundary for the POS terminal experience.

## Responsibility

This package contributes one POS terminal view and navigation entry. It reads
an operational terminal projection and delegates sale launch to a host-injected
`POSTerminalPort`.

The POS plugin is a composition surface, not a second transaction engine:

- Product/Catalog provide product discovery and identity.
- Cart owns cart state.
- Checkout orchestrates the sale journey.
- Order owns commercial order lifecycle.
- Payment owns authorization/execution.
- Supply Chain owns inventory and availability.
- Optional hardware integrations are separate adapters.

The host can compose these capabilities behind `startSale`; this package does
not import legacy POS models, Riverpod, GoRouter, `ky_core`, backend clients or
persistence.

## Host security obligations

The terminal ID is an input selector, never an authorization claim. The host
adapter must derive tenant/workspace and principal from trusted authentication,
authorize terminal/register access, validate register/session state, and apply
transaction idempotency in the owning services. UI capability visibility is
not authorization.

## Status

This is a plugin boundary and terminal shell example, not a production POS
backend or a migration of the legacy cashier routes. Legacy POS workflows
remain in place until owning host services and compatibility tests exist.

Run package checks from this directory with `flutter pub get`,
`flutter analyze` and `flutter test`.
