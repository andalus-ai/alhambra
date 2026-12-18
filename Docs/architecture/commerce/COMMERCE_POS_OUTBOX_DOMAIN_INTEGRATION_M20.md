# Commerce POS outbox domain integration M20

## Outcome

M20 brings the M19 outbox-domain extraction onto the current `main` line.
The prior M19 PR was merged into the M18 feature branch; it did not make the
extracted implementation available on `main`. This integration applies the
M19 source/test changes to the current main tree without merging the stale
feature branch history or overwriting unrelated main-branch work.

## Integrated contracts

- The pure-Dart `alhambra_commerce_pos_domain` public barrel exports the
  outbox state, activity and codec contracts.
- The POS legacy source paths remain forwarding exports for compatibility.
- The canonical `kaysir.pos.order_outbox.v1` fixture is owned by the domain
  package; the host compatibility test reads that fixture.
- Package-level tests cover the outbox state and codec contract.
- The duplicate host fixture is removed.

## Dependency and ownership

The host already declares a path dependency on
`alhambra_commerce_pos_domain`. The package remains Flutter- and persistence-
independent. The host continues to own encrypted snapshot storage, key
resolution, scheduling, transport submission and transport-specific error
classification.

## Consumer migration status

This milestone does not remove legacy forwarding exports. A complete source
consumer inventory (including conditional imports, generated references and
external/downstream packages) must be established before migrating remaining
consumers or starting a deprecation window. The host persisted-contract test
intentionally continues to exercise the compatibility import paths.

## Validation

The integration is based on the current main commit and applies only the
outbox extraction source, fixture and tests. GitHub-side source/tree changes
were created. Dart/Flutter format, analyze and test commands have not been
run in this environment; CI evidence remains required.
