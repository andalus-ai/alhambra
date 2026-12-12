# POS Legacy Audit and Hardware Boundary — M9

## Scope

M9 audits the existing POS experience/data contracts and introduces an optional,
vendor-neutral hardware plugin boundary. It deliberately does not migrate
cashier routes or rewrite legacy repositories without a complete consumer and
persistence compatibility proof.

## POS behavior and contract findings

- The POS data-contract model is centralized by
  `POSDataTraitContracts` in `pos_data_contract.dart`. Core, inventory and
  service contract files are definition groups, not competing registries.
  Preserve the facade and its current trait keys during migration.
- The contract vocabulary includes catalog, menu, orders, customers, payments,
  promotions, inventory, variants, weighted items, serial/batch tracking,
  bundles, modifier groups, table service, appointments, deposits,
  age-restricted items and service tickets. Several are projections of
  Product, Order, Payment or Supply Chain data, not POS-owned master data.
- `POSFeatureModules`, behavior profiles, data traits, product profiles,
  runtime packs, commerce-channel behavior and touch-layout profiles describe
  different dimensions (features, data shape, policy, channel and presentation).
  Similar naming alone is not proof they are duplicates. A future consolidation
  should define their ownership and reference graph before merging them.
- The current cashier provider still creates process-local cart/order state
  from legacy Product and ecommerce Order models. It is not a durable,
  tenant-scoped POS backend and must not back the Alhambra plugin ports.
- The terminal provider currently uses a legacy API service and a local
  selected-terminal state provider. The terminal ID is not an authorization
  boundary.

## Hardware findings

- Existing scanner service methods are placeholders; the service only exposes
  a broadcast stream and empty initialize/start/stop implementations.
- Existing scanner/printer settings are legacy configuration models, not
  hardware transport adapters or evidence that a device is reachable.
- The legacy receipt model imports Product and defines its own PaymentMethod
  enum and monetary fields. Receipt rendering should consume a stable Order /
  Checkout print projection rather than become another owner of product or
  payment state.
- The two cash-drawer settings screens under `cash_drawer/` and
  `cashdrawer/` have identical content. The two printer settings screens
  are near-duplicates. They are candidates for consolidation, but this
  milestone leaves both import paths intact because a full consumer/route
  search and widget compatibility test has not been completed.
- The existing hardware settings providers mix scanner, printer and drawer
  configuration with legacy supervisor approval and placeholder persistence.
  They are not suitable as plugin adapters.

## New plugin boundary

The new `examples/commerce_pos_hardware_plugin` package contributes a
read-only hardware status view and exports optional host ports:

- `POSBarcodeScannerPort` for scan streams and explicit start/stop;
- `POSReceiptPrinterPort` for idempotent, already-rendered print jobs;
- `POSCashDrawerPort` for drawer operations carrying a host-issued approval
  reference;
- `POSHardwareStatusPort` for the status projection used by the view.

No vendor SDK, platform transport, pairing flow, device credential, persistence
or operating-system permission is included. Hosts compose only the adapters
available on the target platform and terminal. Cash drawer authorization and
audit remain host responsibilities; the plugin status view exposes no
unauthenticated device action.

## POS outbox integrity/security gate

The current local outbox store has a default literal encryption password
(`kaysir-pos-outbox-local`). This is not an acceptable production key
management strategy. Do not simply rotate or remove it in place: doing so can
make existing locally encrypted data unreadable, and the imported LocalDB
service's migration/key-rotation contract has not been verified here. Before
production use, inject a key from the host's secure storage/key-management
capability and provide an explicit, tested migration for existing installations.

The repository's outbox decoder also catches every decode error and silently
returns an empty outbox. That can hide queued orders after a corrupt or
incompatible snapshot. Treat this as a data-integrity blocker: add observable
corruption handling and recovery/quarantine behavior before relying on this
store for durable offline sales. The M9 plugin boundary does not depend on
this legacy store.

## Migration gates

1. Build a complete route/import/consumer graph for cashier, terminal,
   order, payment and hardware screens.
2. Replace process-local state only when tenant-scoped host Cart, Checkout,
   Order, Payment and terminal services are available.
3. Preserve outbox snapshots with versioned migration, key rotation and
   corruption recovery tests before changing storage.
4. Move receipt rendering to an owning Order/Checkout projection.
5. Consolidate duplicate settings screens only after route and import
   compatibility checks.
6. Implement vendor/platform adapters independently and test device disconnect,
   timeout, duplicate scan/print, permission denial and resource cleanup.

## Verification

The dedicated POS Hardware Plugin workflow resolves dependencies, runs
Flutter analysis and package tests, and tests shared Plugin API contracts.
