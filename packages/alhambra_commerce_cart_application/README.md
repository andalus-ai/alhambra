# Alhambra Commerce Cart Application

Host-composed application services over `alhambra_commerce_cart_domain`.
No Flutter, Riverpod, database, Checkout, Payment, Order, POS or F&B dependency.

The trusted host constructs `CartExecutionScope`. Authorization is checked
before transaction execution. The transaction adapter is responsible for
atomic revision enforcement, idempotency replay, persistence, audit and outbox.

Add-line matching uses Product ID, nullable variant ID and the complete
selected attribute map. Maps compare by key/value content, not insertion order.
The adapter must perform matching inside the revision-checked transaction to
avoid races. No pricing or monetary calculation occurs here.
