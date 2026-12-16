# Supply Chain Inventory application

Host-composed application services for receiving, reservations, lot lifecycle
and exact-quantity stock movements. Trusted identity, authorization and
persistence are supplied by the host.

Use the stock movement service for unreserved issue, waste, disposal and
positive/negative adjustments. Each command requires a revision, exact
coefficient/scale quantity, reason and source reference. The adapter prevents
consuming reserved quantity and records an append-only movement with audit and
outbox effects atomically.

Consumption/fulfillment of reserved stock is deliberately separate: it needs
an allocation-aware command that reconciles reservation headers, allocation
rows and lot balances. Do not simulate it as an unreserved issue.
