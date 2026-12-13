# Finance M1f — persistence and serialization inventory

**Status:** Partial, source-reviewed inventory; runtime storage coverage is not complete. M1g adds source-confirmed local snapshot adapters and default provider wiring; see [M1g local snapshot and runtime wiring](M1G_LOCAL_SNAPSHOT_AND_RUNTIME_WIRING.md).  
**Audited revision:** `main` at `9ee9c0b9adc019c1a205da28494ad0708b1e7b50`.  
**Branch:** `docs/finance-persistence-inventory-m1f`.  
**Safety:** No runtime source, package manifest, stored record, schema, key or migration was changed.

## Outcome

M1f converts the verified M1 source observations into concrete compatibility records. It deliberately distinguishes:

1. **Confirmed serialization contract** — source explicitly implements a serializer or parser.
2. **In-memory application state** — a repository/model is present, but inspected implementation does not durably store it.
3. **Export surface** — a document or file is produced; this is not automatically an authoritative database format.
4. **Unknown runtime persistence** — storage engine, schema, key, backup and downstream consumer are not established by the inspected source.

The machine-readable companion is [`M1F_PERSISTENCE_INVENTORY.json`](M1F_PERSISTENCE_INVENTORY.json). It records exact source paths, blob identities, facts, unknowns, confidence and required follow-up evidence.

## Reviewed inventory

| Record | Source surface | Confirmed facts | Runtime storage status |
|---|---|---|---|
| FIN-PERSIST-001 | `ky_accounting/.../journal_entry.dart` | `JournalDraft` and `JournalLineDraft` implement JSON read/write. Line `amount` is a JSON number backed by Dart `double`; `date` is ISO-8601 text; `side` and `source` use enum names. Unknown/missing enum values silently default to debit/manual adjustment. | **Unknown.** No storage adapter, database/table, key, version field, backup or remote consumer was established in the inspected model. |
| FIN-PERSIST-002 | `ky_accounting/.../ledger_posting.dart` | `LedgerPosting` and `LedgerPostingLine` implement a separate JSON read/write shape. `amount` is a JSON number backed by `double`; dates are ISO-8601 text; enum parsing shares the permissive fallback behavior. | **Unknown.** Do not assume the posting DTO is stored just because it has JSON methods. |
| FIN-PERSIST-003 | `ky_billing/.../billing_invoice.dart` and create repository | Invoice model has `tenantId`, `amount: double`, date and status, but no currency or serializer in the inspected model. The inspected create repository is explicitly demo/in-memory and generates a timestamp-derived ID. | **No durable persistence demonstrated** by the inspected create implementation. Other implementations/consumers remain unreviewed. |
| FIN-PERSIST-004 | `ky_billing/.../billing_invoice_issue_outbox_repository.dart` | The inspected concrete repository stores entries in a process-local `Map`; idempotency key and draft fingerprint are checked in memory. A null/empty tenant filter means unscoped results. | **In-memory only** for this implementation. No database schema, durable transaction, restart recovery or tenant authorization boundary is demonstrated. |
| FIN-PERSIST-005 | `ky_currency/lib/currency.dart` | FX rates, conversion amounts and manual rates use `double`; HTTP response is decoded into a map of doubles. Fetch failures return mock rates as success. | **Not established as persistence.** Treat as a numeric/wire compatibility and provenance risk, not as proof of stored FX records. |
| FIN-PERSIST-006 | `financial_closing/syirkah.dart` | Report form state and revenue/expense/profit-share calculations use mutable in-memory objects and doubles. Source imports PDF/DOCX and file/share APIs. | **Export path requires follow-up.** Inspected source does not establish a durable canonical report schema or persisted financial ledger. Exported documents may still be user-retained records and need format fixtures. |

The full record-level details and explicit unknowns are in the JSON companion. “Unknown” means not proven by this bounded inspection; it does not mean that no storage or consumer exists elsewhere.

## Important compatibility findings

### Journal and ledger JSON are two distinct legacy shapes

The journal draft and ledger posting models must be inventoried independently. Both expose an `amount` numeric field, but the posting DTO also carries posting identity and timestamps. Do not collapse the two formats or treat a draft as a posted ledger record.

The current parser defaults unknown/missing `side` to debit and unknown/missing `source` to manual adjustment. This is a high-risk compatibility behavior: malformed or newer values can be reinterpreted as valid financial facts. A future versioned reader must reject or quarantine unsupported values; it must not silently change their accounting meaning.

### Billing has an application contract, not a proven durable store

The inspected `DemoBillingInvoiceCreateRepository` returns an in-memory invoice. The inspected outbox implementation is also in-memory. These classes are useful as prototypes/contracts but do not establish durable invoice issuance, restart-safe delivery, database uniqueness, or tenant isolation. A future durable adapter must preserve stable idempotency and tenant/legal-entity scope in its transaction boundary.

### Numeric and export surfaces are not equivalent to persisted schemas

Currency conversion and Syirkah report code contain floating-point financial values, but the inspected source does not prove a canonical persisted schema. Keep them as separate compatibility risks until actual storage/export adapters and representative outputs are inspected. Do not invent a currency, precision, or migration rule from display formatting.

## Evidence and confidence

- Source paths and blob SHAs in the JSON file identify the exact inspected files.
- Confidence is **high** for the source-level facts explicitly visible in those files.
- Confidence is **low/unknown** for runtime reachability, production usage, durable storage, external consumers and historical records where no direct evidence was inspected.
- M1e's CI artifact remains a lexical candidate index. It is not a substitute for runtime adapter review. The relevant GitHub Actions jobs were still queued at the latest check and no artifact was available.

## Remaining M1f work before this inventory can be called complete

- [ ] Obtain and review the merged M1e `finance-persistence-candidates.json` artifact; disposition every Finance candidate. M1g documents eight known local snapshot adapters, but this is not a substitute for the full candidate artifact.
- [ ] Trace every caller, repository implementation, provider registration, route and package consumer of the journal and ledger JSON models.
- [ ] Search all Finance source for adapters not visible in the selected files: preferences, Hive, SQLite/Drift, object stores, files, secure storage, remote APIs, events and generated serializers.
- [ ] Inspect platform-specific Android/iOS/web storage and any host-provided persistence adapters.
- [ ] Inspect Syirkah PDF/DOCX export code, output filenames/locations, sample documents and downstream workflows.
- [ ] Identify historical fixtures, backups, import/export files and records from deployed versions; preserve redacted representative fixtures.
- [ ] Record storage schema/table/collection/key, version, migration entrypoint, transaction/rollback, encryption/key ownership, backup/restore and tenant/company scope for each discovered adapter.
- [ ] Confirm external/downstream consumers outside this repository.

## Financial migration gate

No legacy amount is eligible for automatic conversion until its currency, source schema, scale and rounding rule are evidenced. In particular:

- Never convert historical binary floating-point values to exact Money by simply stringifying the current runtime value.
- Never infer currency from locale, symbol, tenant default or display formatting.
- Preserve the original payload and provenance; quarantine ambiguous values for reviewed remediation.
- Use the canonical coefficient-string/scale/currency representation from [M2-A Money contract](../../FINANCE_MONEY_CONTRACT_M2A.md) for new authoritative values.
- Keep legacy readers and fixtures until consumer migration and backup/restore are proven.
- Posted accounting history remains append-only; corrections use reversal/adjustment entries.
- A migration must be deterministic, idempotent, restart-safe and reconciled by currency, tenant/company, row count and debit/credit totals.

## Decision

M1f establishes a **partial verified source inventory**, not a complete runtime persistence map. Keep all existing formats and source files unchanged. M1g has now source-reviewed eight default local snapshot adapters and documented their keys, provider wiring and material failure/security risks. The overall inventory remains incomplete until the M1e candidate artifact, external LocalDBService implementation, host/platform backends, consumers and historical records are traced. Do not begin destructive migration or source retirement on the strength of this inventory alone.

## Related documents

- [Finance capability architecture](README.md)
- [M1 source and consumer audit](M1_SOURCE_AND_CONSUMER_AUDIT.md)
- [M1d ownership and migration disposition](M1D_OWNERSHIP_AND_MIGRATION_DISPOSITION.md)
- [M1e persistence and serialization evidence](M1E_PERSISTENCE_AND_SERIALIZATION_EVIDENCE.md)
- [M1-C monetary serialization audit](../../FINANCE_MONETARY_PERSISTENCE_AUDIT_M1C.md)
- [M2-A Money contract](../../FINANCE_MONEY_CONTRACT_M2A.md)
