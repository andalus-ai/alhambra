# F&B Unified Design-System Extraction — M15 Billing Empty States

## Outcome

Migrated the two legacy Billing empty-state widgets to the existing canonical Alhambra UI primitives:

- `BillingEmptyState` composes `AHSectionSurface` and, when an icon is supplied, `AHIconBadge`.
- `BillingInvoiceEmptyState` composes both shared primitives.
- Existing Billing widget names and constructor argument names remain in place.
- Billing continues to own invoice/no-result copy, optional action content, alignment and composition.
- No new shared empty-state component or UI package was introduced.

## Why this is safe as a focused migration

The source audit established that these two widgets are bounded presentation components and can import the shared primitives directly. Their own source files do not require the broad Riverpod route barrel.

The package manifest now declares the direct local `alhambra_ui` dependency. This is sufficient for these widget entry points and their focused tests; it does not resolve every import in the legacy `billing.dart` barrel or claim that `ky_billing` is a production-ready SDK.

The root `lib/ky_billing.dart` remains intentionally unchanged. It is not expanded to export the monolithic legacy UI/application surface. The package's unrelated legacy dependencies, host route integrations, exact-money migration, durable adapters and runtime consumers remain gated by the Finance audits.

## Presentation behavior

### BillingEmptyState

- Preserves the existing required message, optional title/icon/action, padding, radius, alignment and text-alignment controls.
- Uses `AHSectionSurface` for surface, border and padding.
- Uses `AHIconBadge` for optional icon presentation.
- Default surface, border, icon and text colors now follow the active Material theme.
- Existing explicit color arguments remain accepted as overrides. The corresponding public color fields are now nullable so the theme can supply defaults.

### BillingInvoiceEmptyState

- Preserves the default and caller-supplied invoice-filter message.
- Preserves 16px horizontal / 8px vertical outer spacing, 24px inner padding, 10px radius, 48px icon container and 28px icon size.
- Uses theme-derived shared surface and icon treatment rather than hard-coded white/light colors.

## Ownership

| Concern | Owner | Contract |
|---|---|---|
| Surface chrome, border and theme defaults | `packages/alhambra_ui` | `AHSectionSurface` |
| Neutral icon container | `packages/alhambra_ui` | `AHIconBadge` |
| Invoice/no-result meaning and localized copy | Billing | Existing Billing widget constructors |
| Optional action and callback | Billing caller | Caller supplies the action widget |
| Alignment and compact composition | Billing | Remains in the existing Billing widgets |
| Root package API and host route integration | Finance/host composition | Not changed in M15 |

## Tests added

`modules/finance/ky_billing/test/billing_empty_states_test.dart` covers:

- Shared primitive composition and caller-owned action invocation.
- Explicit color overrides.
- Default and custom invoice empty-state messages.
- Dark-theme rendering.
- Long copy under increased text scaling.

## Compatibility notes

The widget class names and constructor parameter names remain stable. `BillingEmptyState` color parameters changed from non-nullable fixed defaults to nullable theme overrides. Existing source callers passing `Color` values remain valid; consumers reading these public widget fields must now handle nullable values.

The new default visual colors are theme-derived, so they intentionally differ from the former hard-coded light palette. Callers requiring a fixed legacy palette can pass the previous explicit colors.

The existing legacy `billing.dart` barrel still exports these widgets. No route, provider, invoice model, serialization format or persistence behavior was changed.

## Validation status

- Source implementation and focused widget tests added.
- Package manifest declares the direct `alhambra_ui` dependency.
- Formatter, analyzer and Flutter tests were not run in this GitHub-only editing session; CI results will be reported separately.
- No production package-readiness, invoice issuance or persistence guarantee is claimed.

## Next milestone

M16 should recover and validate the real legacy Billing consumer graph and host composition, then split unrelated product/release/diagnostics workspaces from invoice lifecycle by evidence. Do not expand the root public barrel until the dependency and consumer graph is complete.
