# Commerce POS outbox consumer migration M20

## Outcome

M20 migrates the in-repository POS application consumers that directly used
the legacy outbox state/activity/codec forwarding files to the canonical
`alhambra_commerce_pos_domain` public library.

Production consumers migrated:

- repository and repository-provider codec/state imports;
- outbox provider and auto-sync provider;
- sync, summary, freshness, browser and display helpers;
- activity presentation and timeline widget;
- outbox entry tile and details dialog.

The migration changes imports only. It does not alter state transitions,
serialization, persistence, encryption, retry scheduling, network behavior,
Riverpod ownership or user-facing presentation.

## Compatibility policy

The three legacy files remain intentionally available as forwarding exports:

- `order_save_outbox.dart`;
- `order_save_outbox_activity.dart`;
- `order_save_outbox_codec.dart`.

The host persisted-contract test deliberately continues to import those paths
to prove compatibility. Do not remove or deprecate the facades in this
milestone. A separate follow-up must search downstream repositories and
external consumers, publish a migration window, and verify package release
availability before retirement.

## Scope and limitations

The migration is limited to the identified POS outbox production consumers in
this repository. It is not evidence that every downstream repository or every
possible import in external consumers has migrated. It does not resolve the
LocalDB/encryption-key migration contract, nor does it establish durable or
exactly-once delivery guarantees.

## Validation

The diff is source-import and documentation focused. CI must run the POS host
analyzer/tests, the pure-Dart package analyzer/tests and the persisted fixture
compatibility test. No local Dart/Flutter execution is claimed by this change.
