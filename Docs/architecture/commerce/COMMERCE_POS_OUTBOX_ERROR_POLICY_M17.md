# Commerce POS outbox error policy M17

## Outcome

M17 removes the Kaysir/Dio error utility from the POS outbox state and codec
logic. The pure Dart POS domain package now defines
`POSOrderSaveErrorMessagePolicy` and a conservative fallback implementation.

The legacy POS application provides `KaysirPOSOrderSaveErrorMessagePolicy`,
which delegates transport-aware classification to the existing
`DioErrorUtil.safeMessage` and retains the existing infrastructure-message
filter. Riverpod composition injects this adapter into both state transitions
and persisted-snapshot decoding.

## Ownership

- POS domain: error-policy contract and safe fallback behavior.
- Legacy Kaysir adapter: Dio/transport exception classification and current
  English user-facing messages.
- Host composition: chooses the policy implementation.
- Outbox state and codec: consume the policy; they do not import Kaysir/Dio.

## Compatibility

- Existing `friendlyPOSOrderSaveFailureMessage` and
  `friendlyPOSOrderSyncFailureMessage` functions remain available.
- Existing persisted schema `kaysir.pos.order_outbox.v1` and JSON fields are
  unchanged.
- The Alhambra POS Riverpod composition explicitly supplies the legacy
  Kaysir policy, preserving current user-visible error behavior.
- Standalone consumers that do not provide a policy fail closed to the
  generic queued-order fallback; raw exception text is never surfaced by the
  default policy.

## Extraction boundary

The state and codec remain in the legacy POS module in this milestone. Their
behavior has existing consumers and persisted-data compatibility requirements;
moving them without a package-level fixture suite would combine too many
behavioral changes. M18 should extract activity/state/codec together after
capturing golden JSON fixtures for the current schema, status recovery,
idempotency checks, activity retention, malformed maps and error sanitization.

## Validation

- Added pure Dart tests for the fallback policy and raw-error non-disclosure.
- Existing POS composition explicitly injects the Kaysir adapter.
- Formatter, analyzer and tests must run in CI before merge; no local
  toolchain execution is claimed.
