# Supply Chain Inventory Application Rules

- Application services orchestrate; they do not own identity, persistence or
  outbox delivery.
- Only trusted host composition may construct and pass execution scope.
- Always authorize the operation and concrete product/warehouse scope.
- Canonical fingerprints must be versioned and derive from typed normalized
  fields, never arbitrary JSON serialization or floating-point values.
- Generate distinct stable IDs for lot, audit and outbox records.
- Keep the transaction port atomic; never report success before commit.
- Do not put authorization claims or trusted tenant IDs into client commands.
