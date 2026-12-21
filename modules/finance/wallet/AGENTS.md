# Finance Wallet contributor guidance

These rules supplement `modules/AGENTS.md` and `modules/finance/AGENTS.md`.

- Keep the package pure Dart and independent of Flutter, Passenger, Mobility,
  Riverpod, storage plugins, payment-provider SDKs and UI concerns.
- Use `ky_money` for all monetary values. Never accept binary floating point
  as a canonical amount.
- This package defines contracts/read models only. Do not add client-side
  balance mutation, minting, ledger posting or authorization shortcuts.
- Finance owns wallet accounts and posted ledger movements. Payment owns
  instruments, attempts, gateways and settlement integration.
- Require trusted application/backend boundaries for tenant and owner scope,
  authorization, idempotency, concurrency and durable audit history.
- Keep snapshots immutable and defensively copy collections.
- Add tests for currency consistency, non-negative balance, immutability and
  signed transaction semantics.
- Do not migrate Passenger persistence until a versioned, loss-aware migration
  and rollback path is tested against existing stored JSON.
