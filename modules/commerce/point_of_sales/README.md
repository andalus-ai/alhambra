# Point of Sale (POS)

Status: **legacy application module under staged extraction**. This directory
contains the current cashier, order, payment, promotion and numpad workflows.
It is not yet an independently installable Dart/Flutter package.

## Ownership

- `cashier/`: cashier experience, terminal composition, screens, providers,
  layouts and widgets.
- `order/`: POS order models, payload mapping, checkout presentation and
  offline outbox/synchronization.
- `payment/`: legacy POS payment/tender models and presentation. Payment
  execution and authoritative transaction state belong to the Payment
  capability/host.
- `promotion/`: POS promotion presentation and selection. Promotion
  eligibility/calculation must be owned by the appropriate Commerce service.
- `numpad/`: reusable POS input UI.

Do not assume that directory separation currently implies package or domain
independence. In particular, cashier and order state still compose Product,
Customer, Terminal, Payment, Promotion, Commerce API and legacy Kaysir services.

## Persistence

The POS order-save outbox repository uses the host-owned
`POSOrderSaveOutboxSnapshotStore` port. A production host must supply a durable
adapter and an explicit host-managed encryption-key resolver. Missing
configuration fails closed. The in-memory snapshot store is for tests and
transient sessions only.

No LocalDB re-key or offline data migration is performed by this module.

## Extraction

See [POS package extraction map M15](../../../../Docs/COMMERCE_POS_PACKAGE_EXTRACTION_MAP_M15.md)
for the source inventory, dependency evidence, target package boundaries and
the staged migration plan.

## Contribution rules

See [POS AGENTS.md](AGENTS.md) and the repository-level
[AGENTS.md](../../../../AGENTS.md). Keep domain contracts independent from UI,
routing, Kaysir services and concrete persistence. Extract one vertical slice at
a time with its own manifest, public exports, dependency declarations and tests.
