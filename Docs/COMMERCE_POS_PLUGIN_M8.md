# Commerce POS Plugin Boundary — M8

## Scope

M8 introduces a compiled Alhambra POS terminal plugin example. It contributes
one terminal view and navigation item, reads a host-owned terminal projection,
and delegates sale launch through an injected port.

## Ownership

POS owns the counter/terminal experience and composes capabilities. It does
not become a second owner of:

- Product identity or Catalog discovery;
- Cart state;
- Checkout orchestration;
- commercial Order lifecycle;
- Payment authorization/execution;
- inventory, stock, warehouse or availability persistence.

The host composes those owning capabilities behind the POS sale-launch port.
Optional cash drawers, scanners, printers and other devices remain separate
hardware adapters and are not mandatory dependencies of the POS plugin.

## Contract and trust boundary

`POSTerminalSnapshot` is an immutable presentation projection.
`POSTerminalPort` provides terminal read and sale-launch operations.

A terminal ID is a selector, not proof of access. The host adapter must derive
tenant/workspace and principal from trusted authentication, authorize terminal
and register access, validate session state, and enforce transaction
idempotency through owning services. UI capability visibility is not
authorization.

## Legacy migration status

This milestone does not rewrite or delete legacy cashier screens, providers,
models, repositories, order/payment flows, or routes. Existing POS experience
contracts (including POS data traits, behavior profiles and product runtime
packs) remain in place. They contain domain coupling and require a separate
reference and ownership audit before migration.

No production host terminal/register service was found as part of this
boundary extraction. Therefore the new port is a composition seam, not a
production adapter, and legacy route migration remains gated.

## Verification

The dedicated `Commerce POS Plugin` workflow resolves dependencies, runs
Flutter analysis and tests for this package, and runs shared Plugin API tests.
