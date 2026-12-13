

## M1-F record compatibility rules

- Preserve legacy enum values as opaque data until a version-aware decoder can validate them. Unknown journal side/source or approval status/action values must be rejected or quarantined; never silently map an unknown value to debit, manual adjustment or another valid business state.
- Treat the current `JournalDraft`, `LedgerPosting` and `JournalApprovalRequest` JSON shapes as legacy compatibility contracts. The `schemaVersion: 1` snapshot marker is not enforced by the current readers.
- Keep the manual/demo `LedgerTransaction` stream separate from authoritative posted-ledger records and financial statements.
- The M1-F machine-readable record inventory must stay synchronized with its human-readable audit. Unknown host storage semantics and incomplete caller graphs must remain explicitly marked unknown.
