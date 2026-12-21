# Ride capability contributor guidance

These rules apply to this package and supplement `modules/AGENTS.md` and
`modules/mobility/AGENTS.md`.

- Keep this package pure Dart and framework-independent.
- Ride owns ride lifecycle and cancellation policy only where shared semantics
  are established; do not absorb dispatch, fare, wallet, payment, identity,
  driver profile, vehicle fleet, maps or UI ownership.
- Keep stable enum identifiers, cancellation codes and event payload keys
  backward compatible. Add versioned codecs/migrations before changing them.
- Keep actor/tenant identity and authorization trusted at the application or
  backend boundary. Never trust caller-supplied actor or tenant IDs.
- Do not claim local in-memory/demo adapters are durable or production-ready.
- Avoid speculative REST routes, transport clients, persistence entities,
  plugin registration or event buses in this domain package.
- Add focused tests for every lifecycle transition and compatibility contract.
- Do not add a dependency unless a concrete domain need and owner are recorded.
