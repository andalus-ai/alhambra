# Legacy Cashier source (migration only)

Status: **legacy application source; not a production-ready Finance capability**.

This package is retained as historical source for the cashier prototype. Its current contents include product/category/employee/customer screens, ticketing, receipt HTML generation, reports and a local database helper. The package manifest is still a starter Flutter manifest and does not describe a supported standalone capability.

## Ownership disposition

- Register, cashier workflow, checkout, tickets/orders, terminal interaction and receipt presentation belong to Commerce/POS.
- Product/catalog and customer data belong to their respective Commerce/identity capabilities.
- Employee identity and authorization belong to Workforce/Identity and the host.
- Cash drawer accounting, cash movements, deposits, withdrawals, cash over/short and financial reconciliation belong to Finance Treasury/Cash.
- Invoice lifecycle belongs to Billing; journal and ledger posting belong to Accounting.
- F&B-specific service workflows belong to the F&B domain, not this generic package.

Do not merge this package wholesale into Finance and do not treat its screens, local database helper, ticket model, numeric totals or receipt generation as authoritative financial records.

## Migration rules

1. Keep this source unchanged until imports, routes, providers, persistence keys, serialized ticket shapes, backups and consumers have been inventoried.
2. Harvest only reusable financial cash-management behavior after semantic ownership and exact-money contracts are established.
3. Keep POS application behavior in `modules/commerce/point_of_sales` and its extracted POS packages.
4. Preserve legacy imports and persisted formats through reviewed compatibility adapters where real consumers require them.
5. Do not publish this package or claim production readiness.

See [Cashier and POS Consolidation M0](../../../Docs/capabilities/finance/CASHIER_POS_CONSOLIDATION_M0.md) for the ownership decision, source inventory, target boundaries and migration gates.
