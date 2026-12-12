# Commerce POS package extraction map — M15

## Outcome

M15 is an extraction-readiness milestone. It records the actual dependency graph
before introducing package manifests or moving source. The POS tree is not yet a
standalone Dart/Flutter package, and extracting the cashier UI as one package
would pull in unrelated Commerce application services.

The current POS subtree contains **286 Dart files**:

| Area | Dart files | Current responsibility |
|---|---:|---|
| Cashier | 216 | Terminal workflow, experience profiles, cashier screen, providers, layouts and widgets |
| Order | 54 | Order models, payload mapping, outbox, sync and checkout widgets |
| Payment | 8 | Payment/tender models and UI |
| Promotion | 6 | Promotion model, provider and UI |
| Numpad | 2 | Input widget and provider |

These are source counts, not a claim that every file is independently reusable.

## Findings from source inspection

### Cashier is an application composition layer

- `cashier/screens/pos_screen.dart` composes GoRouter, Commerce product data,
  current order state, payment/promotion dialogs, Omni Channel activity, terminal
  selection, and multiple POS experience providers.
- `cashier/states/cashier_provider.dart` still imports the legacy
  `ecommerce/order/cart_item.dart` and `ecommerce/order/order.dart` alongside
  Product and Product providers. It represents a second cart/order mechanism
  beside the newer POS order flow.
- `order/states/current_order_provider.dart` imports Product, Customer,
  Terminal, Payment, Promotion, API service and the POS experience cart behavior.
  It is not a domain-only provider.

### The outbox is a promising first vertical slice, but not package-clean yet

The outbox repository has a host-owned storage port after M14, but its domain
source still has two application dependencies:

1. `order_payload_envelope.dart` imports the POS `Order` model and payload
   mapper. The mapper serializes Product, Customer, Terminal, Payment,
   Promotion and Fulfillment fields into the persisted payload.
2. `order_save_outbox_error_copy.dart` imports
   `package:kaysir/services/network/rest/rest_error_util.dart`.

The outbox model and codec also depend on this error-copy utility. Moving those
files verbatim into a package would merely relocate the old dependency and
would not create a reusable POS capability.

### Plugin example is not the POS feature package

`examples/commerce_pos_plugin` demonstrates host-composed plugin shell
contributions. It intentionally depends on Alhambra plugin API/runtime and does
not package the cashier domain, persistence, order workflow or Commerce
integrations. Keep it as an integration example, not as the source-of-truth
package for POS behavior.

## Target package boundaries

Extract vertical slices under the Commerce capability, with explicit package
manifests and public exports. Keep product-specific POS packages out of neutral
Alhambra foundation packages.

| Target boundary | Owns | Must not own |
|---|---|---|
| POS contracts/domain | Stable POS payload, order/outbox state, idempotency and domain policies | Flutter widgets, router, Dio, LocalDB, product repositories |
| POS application/workflows | Checkout orchestration, host ports, application use cases | Concrete host database, global app singleton |
| POS Flutter UI | Cashier shell, screens, widgets, layouts and interaction state | Persistence implementation or API credentials |
| POS plugin integration | Plugin metadata and contributions adapting POS UI to Alhambra host | POS domain implementation duplicated from the feature package |
| Host adapters | Product/catalog, terminal, payment, API, secure storage and durable outbox adapter | POS domain rules |

Intended dependency direction:

```text
POS Flutter UI ───────┐
POS application ──────┼──> POS contracts/domain
POS plugin adapter ───┘

Host application ──> POS application + UI + plugin adapter
Host adapters ─────> POS application ports / POS contracts
```

The POS domain must not depend on Alhambra plugin runtime. A POS-only product
must be able to compose POS without enabling unrelated Commerce modules or the
Alhambra workbench plugin host.

## M16 extraction sequence

1. **Make the payload envelope domain-owned.** Split the serializable envelope
   value object from the `Order` extension and order-to-payload mapper. Keep
   the legacy mapper as an application adapter so the persisted JSON and
   idempotency key remain byte-for-byte/schema compatible.
2. **Remove the Kaysir error utility from the outbox core.** Introduce an
   explicit, host-injected error-message policy or safe generic domain failure
   code. Keep Dio/Kaysir-specific message rendering in the host adapter.
3. **Extract pure outbox state and codec.** Add a standalone package with
   focused public exports and tests for schema compatibility, corruption,
   retry transitions, idempotency and restart hydration.
4. **Integrate the package back into the legacy POS tree** through forwarding
   exports during a deprecation window. Do not keep two implementations.
5. **Extract order/payment/promotion slices** only after their ownership and
   dependencies are mapped. Reuse shared Commerce contracts rather than
   cloning Product, Money, Customer or Payment models.
6. **Extract the cashier UI last**, after application ports exist for catalog,
   terminal, checkout, payment, fulfillment, routing and permissions.

## Compatibility and safety gates

- Preserve `kaysir.pos.order.v1` and
  `kaysir.pos.order_outbox.v1` until a separately reviewed versioned
  migration is available.
- Preserve the current idempotency key derivation and queued payload semantics.
- Never interpret a missing adapter, missing key or decode failure as an empty
  outbox.
- Do not clear, re-encrypt or rewrite existing offline order data as part of
  package extraction.
- Keep the M14 host-owned `POSOrderSaveOutboxSnapshotStore` boundary.
- Keep legacy forwarding exports until all in-repository consumers migrate.
- Require package-level tests and the full Alhambra Flutter CI before removing
  old import paths.

## M15 validation status

- Source inventory: 286 Dart files across five feature areas.
- Confirmed direct coupling in representative cashier, order, envelope and
  error-copy files.
- No POS package manifest or package lock entry exists today.
- No source files were moved and no runtime behavior was changed in M15.
- This is an evidence-backed extraction map, not a claim that POS is already
  independently installable.
