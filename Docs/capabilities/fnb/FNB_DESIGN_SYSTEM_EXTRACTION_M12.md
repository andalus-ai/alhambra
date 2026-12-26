# F&B Unified Design-System Extraction — M12 Tables and Lists

## Audit scope

Reviewed the canonical `packages/alhambra_ui` component surface and representative table/list consumers in Commerce Inventory, Commerce Order, Finance Accounting, Kitchen and Restaurant. The purpose is to identify reusable presentation contracts, not to standardize unrelated data workflows.

## Existing shared table foundation

`packages/alhambra_ui/lib/src/components/tables/alhambra_data_table.dart` already defines and exports:

- `AlhambraDataColumn<T>`: a label, caller-provided cell builder and numeric alignment hint.
- `AlhambraDataTable<T>`: caller-provided items/columns and an optional row-tap callback.
- Horizontal scrolling around Flutter Material `DataTable`.

This is an existing neutral baseline, but it is deliberately small. It does not provide sorting state, row selection, pagination, column visibility/preferences, responsive card presentation, empty/loading/error states, or a general table-toolbar contract. Its current row callback is attached to each cell. The API uses the legacy `Alhambra` prefix rather than the canonical short `AH` prefix.

Do not introduce a parallel `AHDataTable` or a new table engine before deciding whether this existing API should be evolved, deprecated behind a compatibility facade, or left as a narrow legacy utility. Any such change needs a separate compatibility and consumer-migration plan.

## Consumer patterns and ownership

### Commerce Inventory

- `InventoryProductCatalogAdvancedTable` is a capability-owned, dense operational table. It owns inventory record columns, custom column contributions, sorting, row selection, density, row actions and product-specific cell rendering.
- `InventoryDataTableSurface` owns an Inventory-specific bounded/scrollable surface and clipping treatment.
- Product catalog view state, table preferences, sort state, optional columns and saved views are Inventory contracts.
- Inventory also has tile/card list presentations for stock, warehouses, purchase orders and catalog products. Those are not simply alternative renderers for one universal row model.

Keep Inventory column definitions, domain formatting, selection policy, saved preferences, actions and responsive view decisions in Inventory. Do not move its data-table model or table controls into shared UI.

### Commerce Order

- The legacy `OrderScreen` table shell delegates to its existing pagination component. It does not establish a reusable cross-capability table contract.
- Saved order workspace lists and rows carry order-specific action and workspace semantics.

Keep order pagination, filtering, sort models, row actions and workspace behavior in Commerce Order.

### Finance Accounting

- Accounting invoice and report tables use finance-specific records, currency/date formatting, status interpretation, payment/edit/delete actions and accounting workflows.
- Several report tables are structured financial statements or schedules, not generic CRUD tables. Their row hierarchy, totals, disclosure and numeric presentation are part of report semantics.
- Existing Finance table implementations should not be replaced wholesale by the minimal generic `AlhambraDataTable`.

Keep accounting calculations, report hierarchy, financial formatting, posting rules, action availability and audit-sensitive workflows in Finance. A neutral visual primitive may be used underneath only where its contract preserves these semantics.

### Kitchen and Restaurant

- Kitchen ticket queues render priority-ordered ticket cards and retain station scoping, selection and queue-specific empty messaging.
- Kitchen activity, handoff and service-alert lists are workflow projections with their own ordering and operational context.
- Restaurant reservation lists, next-up lists, menu catalogs and operational panels use purpose-built cards and list compositions.
- `RestaurantSpacedList` is a narrow layout helper for a vertical, caller-built list; it does not own a domain list model.

Do not turn ticket queues, reservation queues or operational cards into a generic data table. Keep workflow ordering, grouping, prioritization, state transitions and domain-specific empty states in their capabilities.

## M12 decision

No new `AHDataTable`, `AHList`, `AHDataGrid`, generic pagination component or universal table/list controller is added.

The audited consumers do not share one stable behavioral contract. The existing generic table is narrower than the operational needs of Inventory and Finance, while Kitchen and Restaurant primarily need workflow-specific card/list compositions. A new wrapper would either duplicate Flutter Material or force unrelated column, selection, pagination and responsive policies into a shared API.

## Shared design-system boundary

The canonical shared package may own neutral, presentation-only table/list primitives when multiple real consumers demonstrate the same contract. Examples of candidate visual concerns—not proposed APIs—include:

- Neutral row/cell spacing and typography treatment.
- Theme-aware table header and divider presentation.
- A reusable selection affordance when selection semantics and keyboard behavior truly match.
- Surface, clipping and horizontal-overflow presentation.
- Accessible focus, semantics, text scaling and RTL behavior.

Capability owners continue to own:

- Data sources, query execution, pagination and virtualization policy.
- Column definitions, sorting/filtering models and persisted view preferences.
- Selection scope, bulk operations, permissions and action availability.
- Domain labels, status-to-visual mapping, numeric/date/currency formatting.
- Responsive decisions where mobile cards represent different information hierarchy or actions.
- Empty/loading/error states where messages or recovery actions are domain-specific.

Prefer Flutter's existing `DataTable`, `PaginatedDataTable`, `TableView`, `ListView`, slivers and layout primitives when they already satisfy the use case. A shared component should add a tested, stable presentation contract rather than rename a Material widget.

## Future extraction gates

Before evolving the shared table API:

1. Trace actual imports and public downstream consumers of `AlhambraDataTable`; preserve source compatibility or provide a deliberate migration facade.
2. Compare at least two independent capabilities that need the same row/column/selection contract. Similar appearance alone is insufficient.
3. Define whether sorting, selection, pagination, sticky headers, row activation and column sizing are caller-owned or part of the primitive. Avoid a kitchen-sink API.
4. Define mobile behavior explicitly: horizontal scrolling, responsive column reduction, or a caller-provided card renderer. Do not silently squeeze dense tables onto narrow screens.
5. Test keyboard navigation, focus order, semantics, touch targets, RTL, text scaling, empty data, long content and large row counts.
6. Keep virtualization and data fetching out of a presentation-only component unless a separate, demonstrated package boundary justifies them.

## Validation

Documentation-only architecture audit. No source code or tests changed. The existing shared table source, public barrel, package instructions and representative capability consumers were inspected on current `main`. No local Flutter test or analyzer run is claimed.
