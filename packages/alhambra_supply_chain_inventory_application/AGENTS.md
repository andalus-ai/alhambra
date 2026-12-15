# Supply Chain Inventory Application Rules

- Application services orchestrate; they do not own identity, persistence or
  outbox delivery.
- Only trusted host composition may construct and pass execution scope.
- Authorize every operation and concrete product/warehouse or reservation.
- Canonical fingerprints must be versioned and derive from typed normalized
  fields, never arbitrary JSON serialization or floating-point values.
- Generate distinct stable IDs for reservation, audit and outbox records.
- Keep the transaction port atomic; never report success before commit.
- Reservation allocation policy is FEFO; eligibility and exact availability
  must be revalidated by the persistence adapter inside the transaction.
- Do not put authorization claims or trusted tenant IDs into client commands.
