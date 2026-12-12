# Finance Monetary Serialization and Persistence Boundary Audit (M1-C)

**Status:** Targeted source inspection; not a complete persistence inventory.  
**Base:** Alhambra `main` at the audit commit.  
**Purpose:** Identify concrete monetary serialization surfaces and block unsafe Money migration until storage consumers are traced.

## Confirmed source evidence

### 1. Accounting journal draft JSON

`modules/finance/ky_accounting/lib/accounting/accounting_core/models/journal_entry.dart` defines `JournalLineDraft.amount` as `double`. Its `fromJson` casts the input to `num` and calls `toDouble()`; `toJson` emits the amount as a JSON number. Debit/credit totals and the difference are accumulated as doubles.

Implication: this is a confirmed legacy JSON shape with a numeric `amount` field, but the source alone does not establish which database, file, backup or remote API stores it.

### 2. Ledger posting JSON

`modules/finance/ky_accounting/lib/accounting/accounting_core/models/ledger_posting.dart` repeats the same double-based amount representation and JSON number encoding for posting lines. It also calculates debit/credit totals using double.

Implication: journal drafts and posted ledger DTOs are separate compatibility surfaces. A migration must account for both, including historical exports and any consumers that deserialize them.

### 3. Posting service

`LedgerPostingService.post` validates against an in-memory account list and constructs a `LedgerPosting`. The inspected implementation does not itself show durable storage, transaction boundaries, idempotency, period locking, audit or outbox behavior. Do not infer that no such behavior exists elsewhere; trace its callers and repositories.

### 4. Currency conversion

`modules/finance/ky_currency/lib/currency.dart` combines currency metadata, FX HTTP access, Riverpod state and conversion UI state. Rates and amounts are doubles. On any fetch exception it returns mock rates as a successful `ExchangeRate`, obscuring provider failure and provenance.

The package manifest inspected on main does not declare the imported Flutter Riverpod, intl or HTTP dependencies. This is a package correctness issue, not proof of runtime persistence.

### 5. Syirkah report

`modules/finance/financial_closing/syirkah.dart` is a standalone Flutter application/report form. Revenue, expenditure, profit share and totals use doubles. The inspected source demonstrates report/export behavior but does not establish a durable persisted schema.

## What is not yet established

This audit does **not** claim a complete inventory of:
- database adapters, table/collection schemas, local key-value stores or cloud repositories;
- serialized API requests/responses, queued events, backups, imports or exports;
- generated serializers, code-generation inputs or runtime registrations;
- downstream applications/packages outside this repository;
- production records currently stored using the legacy numeric fields.

Those require the M1-B source graph plus targeted repository, adapter, route, event and external-consumer tracing.

## Required migration compatibility contract

Before replacing legacy amounts:
1. Preserve the legacy JSON reader behind an explicitly versioned compatibility adapter.
2. Define a deterministic conversion rule for legacy JSON integers and decimal numbers. Do not silently claim binary floating-point values are exact.
3. Record source schema/version, currency context, chosen decimal scale and rounding policy for every migration.
4. Reject or quarantine records whose currency or precision cannot be established; never guess a currency from UI locale.
5. Emit the canonical exact representation using currency code, decimal coefficient string and scale.
6. Keep old and new readers available through a documented migration window; dual-read/dual-write only where the storage transaction can guarantee consistency.
7. Verify round-trip behavior against representative historical fixtures before any destructive rewrite.
8. Ensure exports, backups, event payloads and downstream integrations are versioned independently of UI formatting.

## M1-C acceptance gate

- [ ] M1-B artifact reviewed and all Finance-touching import/export/part/pubspec edges dispositioned.
- [ ] Callers and repositories of journal draft and ledger posting models traced.
- [ ] All Finance persistence adapters, generated serializers and schema migrations inventoried.
- [ ] All Finance event/API/export/backup payloads carrying monetary values inventoried.
- [ ] Currency source and functional-currency context established for each persisted record family.
- [ ] Legacy fixtures captured and deterministic conversion/rejection rules approved.
- [ ] Migration is reversible or has a tested backup/restore plan.
- [ ] Compatibility adapters and tests pass before canonical Money replaces legacy models.

## Decision

M2-B implementation may define and test the isolated exact Money/Currency value types once the dependency graph is reviewed, but it must not rewrite these JSON models or stored data until the acceptance gate above is satisfied. No source files or persisted records are changed by M1-C.
