# M3-J-A — authoritative posting-context conformance

**Status:** Implemented as a validator-focused test milestone.  
**Scope:** Typed financial-period state and regression coverage for the M3-G fail-closed validator.  
**Boundary:** This does not implement the missing host-owned CoA/period persistence adapter.

## Changes

- The validator now uses the domain-level `FinancialPeriodCloseRecord.isClosed` contract rather than comparing the enum's serialized name to a string.
- Added direct conformance tests for:
  - tenant/company scope being forwarded on every account and period lookup;
  - active and postable accounts with matching currency;
  - missing, inactive, non-postable and wrong-currency accounts;
  - open and explicitly reopened periods;
  - rejection of closed or missing periods;
  - the period end-date boundary;
  - fail-closed behavior when the transaction does not implement the context capability.

## Safety properties retained

- The validator reads through the transaction passed by the coordinator; it does not query a cache, provider, or separate repository.
- The transaction contract still requires tenant and company scoping and must reject ambiguous period matches.
- The current SQLite exact-ledger adapter still does not implement CoA/period reads. It therefore remains incompatible with this validator and posting remains disabled unless the host supplies a transaction-bound implementation.
- These tests exercise the validator contract using a reference fake. They do not prove SQLite locking, cross-process isolation, or host persistence integration.

## Next integration gate

The host's canonical CoA and period write paths must be identified and wired to the same database session as exact ledger, idempotency, audit and outbox. Only then can adapter-level concurrency and close-versus-post race tests establish production readiness.
