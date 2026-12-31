# Billing Invoice Draft Coordinator — M19

**Status:** Additive application use case and optional SQLite draft-store adapter.
**Base:** M18 merge commit `fd57da0cd9bf4c295507ac60faa276a84ca5306e`.

## Decision

M19 connects the M18 exact-revision billable-source boundary to Billing's
existing mutable draft table. It does not create a second draft persistence
schema or depend on the legacy Flutter/Riverpod Billing package.

The host supplies trusted `BillingScope`, authorizer, source reader,
canonical fingerprint verifier, clock and draft store. The coordinator
authorizes first, resolves the exact source revision, checks source identity
and tenant/legal-entity scope, requires fingerprint verification, then creates
an immutable version-1 draft-content snapshot.

## Added contracts

- `BillingInvoiceDraftSnapshot` in `ky_billing_domain`: versioned, strict
  draft content with draft ID, tenant/legal-entity scope, immutable M18 source
  snapshot, rounding policy code, locale, payment terms and due date.
- `BillingInvoiceDraftCoordinator` in `ky_billing_application`: authorized
  source-to-draft use case.
- `BillingInvoiceDraftAuthorizer`: host permission check.
- `BillingBillableSourceFingerprintVerifier`: host/source-adapter proof that
  canonical source content matches the declared algorithm and fingerprint.
- `BillingInvoiceDraftStore`: atomic create-or-replay port.
- `BillingSqliteInvoiceDraftStore` in `ky_billing_sqlite`: adapter over the
  existing `billing_drafts` table in schema v2.

## Invariants

1. Caller allocates a stable draft ID and reuses it for retries.
2. Source reader must return exactly the requested source system/type/ID/revision.
3. Source tenant and legal entity must match trusted `BillingScope`.
4. Fingerprint verifier runs before any draft write; unsupported algorithms or
   mismatched canonical content fail closed.
5. Draft content reuses the exact source snapshot and exact Money evidence;
   no amount, discount, tax or FX calculation occurs in Billing.
6. Draft ID is unique within tenant + legal entity.
7. Identical retries return the original persisted payload and revision.
8. Reusing the same draft ID with different source evidence or draft terms
   raises `BillingInvoiceDraftConflict`; it does not overwrite the prior draft.
9. SQLite store uses the existing host transaction and never opens/closes the
   database connection.
10. Draft creation does not issue an invoice, reserve a legal invoice number,
    create AR, post GL, execute payment or mutate Commerce.

## Deliberate limitations

This milestone creates new drafts only. Draft editing/revision CAS, approval,
tax refresh/recalculation, conversion to an issue snapshot, issue authorization
and issue transaction remain separate lifecycle operations. The source
fingerprint verifier is an injected trusted port; M19 does not invent
canonical JSON rules or claim that checking a non-empty digest is sufficient.
The existing legacy Billing `double` draft and composer are not adapted or
silently converted.

## Validation

Tests cover strict versioned draft serialization, scope mismatch, exact source
revision, authorization and fingerprint failures, SQLite persistence, identical
retry replay and changed-content conflict. No local Dart/Flutter test,
formatter or analyzer run is claimed. CI remains the validation evidence.
