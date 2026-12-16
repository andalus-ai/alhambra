# Supply Chain Inventory SQLite adapter

This package implements receiving, lifecycle transitions, FEFO reservations
and append-only exact-quantity stock movements against the shared
`alhambra_data.Database` contract.

Stock movement commands support unreserved issue, waste, disposal and
positive/negative adjustments. The adapter enforces trusted warehouse scope,
expected lot revision, exact quantity scale and available quantity (on-hand
minus reserved). It atomically updates the lot balance/status and writes the
movement ledger, idempotency result, audit and outbox event. A zero balance
becomes depleted, or disposed for a disposal movement. Reserved quantities
cannot be consumed through this path.

Schema v4 permits a zero physical balance while preserving the invariant
`0 <= reserved <= onHand`. Migration rebuilds the lot table transactionally
and preserves existing rows; a scoped movement ledger is added. Corrections
are compensating movements, not updates to historical entries.

Outbox delivery remains at-least-once and is not performed here. The host owns
connection lifecycle, authorization, evidence verification, encryption and
backup policy. SQLite is not a global multi-device stock authority.
