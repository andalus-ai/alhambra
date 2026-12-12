# ky_financial_core

**Status: legacy Finance application package; not a framework-neutral Finance Core.**

The source tree contains a broad set of Finance workflows and UI/provider code, including receivables/payables, journals, payment, tax, budgeting, bank, assets and trial balance. Its public library barrel is currently empty, and the package is coupled to Flutter/Riverpod and other presentation/application concerns.

Do not treat the package name as proof of a clean domain core. Split responsibilities into bounded Finance sub-capabilities, recover public APIs and keep domain contracts independent of Flutter, routing, persistence and provider SDKs. Payment execution, inventory quantities and provider integrations must retain their own owners.

See [Finance module family](../README.md), [Finance capability](../../../Docs/capabilities/finance/README.md) and [M0 consolidation baseline](../../../Docs/FINANCE_MODULE_CONSOLIDATION_M0.md).
