# Finance posting lifecycle and caller trace M1-E

## Scope and evidence boundary

Targeted source trace against 70fddccbbf1b5a06b76c0d94ab87564c94a19c5c. This follows the manual journal approval UI, approval notifier, posting service, posted-ledger notifier/repository, and receivable/payable/period-close posting service entry points. It is not a complete repository-wide call graph; the M1-B scanner workflow must pass before its repository-wide artifact can be reviewed.

No production posting behavior, persistence format, database key, or financial record is changed here. The only executable change in this milestone repairs the scanner's Markdown evidence output so its existing regression test passes.

## Confirmed manual journal posting path

The current manual approval UI in modules/finance/ky_accounting/lib/accounting/screens/journal_approval_screen.dart performs this synchronous sequence:

1. Checks the financial-period posting guard using provider state.
2. Calls LedgerPostingService.post(draft, chart), which validates the draft and constructs a LedgerPosting in memory.
3. Calls PostedLedgerNotifier.addPosting(posting).
4. Calls JournalApprovalQueueNotifier.markPosted(requestId, postingId).
5. Displays “Journal posted to general ledger”.

The sequence does not await a durable commit. PostedLedgerNotifier.addPosting invokes the synchronous repository appendPosting contract and immediately refreshes provider state. The default LocalPostedLedgerRepository.appendPosting starts _queuePersist() with unawaited; storage errors are not returned to the UI action. The approval notifier then marks the request posted independently and writes the approval snapshot through another fire-and-forget path.

Consequences:

- The UI success message means the in-memory flow completed, not that a durable ledger transaction committed.
- The approval request can be marked posted while the ledger snapshot write later fails.
- There is no shared atomic boundary covering period validation, duplicate/idempotency enforcement, ledger append, approval transition, audit evidence and an outbox event.
- The period-open check is a read before the append, not a lock/constraint held through commit; concurrent requests can race.
- The screen catches synchronous exceptions only. Asynchronous storage failure is outside that catch.

## Other posting service entry points

The inspected service classes also construct postings without committing them to the repository:

- PayablePostingService.postBill and postPayment build journal drafts and return postingService.post(...).
- ReceivablePaymentPostingService.postPayment does the same for receipt allocation.
- PeriodClosingEntryPostingService.post checks the supplied period-close records and duplicate closing entry against a caller-provided iterable, then returns an in-memory posting.
- JournalReversalService creates a reversal approval request; it does not itself post the reversal.

These are draft-to-posting factories/validators, not durable posting coordinators. Their callers and any external adapters still require a complete consumer trace before a shared coordinator can safely replace them.

## Repository and notifier boundary

- PostedLedgerRepository.appendPosting is synchronous and returns no durability result.
- HydratablePostedLedgerRepository.persist exists but is not part of the append contract used by the UI.
- The local implementation persists a whole-list snapshot, and its asynchronous write queue absorbs a prior write failure before attempting the next write.
- JournalApprovalRepository.replaceAll is also synchronous. Its local implementation queues a separate whole-queue snapshot write.
- The approval audit trail is part of the mutable request snapshot; it is not an independently append-only ledger/audit stream.
- The legacy ledgerProvider remains a dummy-backed editable transaction list. combinedLedgerProvider combines it with the posted-ledger projection, so reports/screens can show both demo/manual rows and posted entries.

## CI failure diagnosis and correction

M1-B run 48955006822 failed in test_records_missing_local_uri_and_registration_markers. The scanner's JSON graph already included scannerMode: literal-uri-regex; manual-review-required, but markdown_report() omitted that mode. The test correctly expected the Markdown evidence to disclose the review requirement.

This milestone adds the scanner mode to the Markdown summary. It preserves the existing test and makes the JSON and Markdown evidence consistent. The next workflow run must confirm all scanner tests and artifact generation; no passing CI is claimed before that run completes.

## Recommended target design

Introduce one host-injected PostingCoordinator (name illustrative; final API follows host persistence discovery) as the only production path to commit a journal. It should accept an immutable posting command containing explicit tenant and legal-entity scope, source identity/idempotency key, journal draft, actor/approval context, and evidence references.

The coordinator must perform, within one durable transaction or an explicitly documented transactional outbox boundary:

1. Validate scope, account state, exact-money balancing and source identity.
2. Enforce unique idempotency/source constraints and detect duplicate journal/reference.
3. Enforce period-open policy under the same commit boundary (or a database constraint/lock with equivalent concurrency guarantees).
4. Persist immutable posting header and lines.
5. Persist the approval transition and append-only audit evidence.
6. Persist an outbox event for downstream consumers.
7. Return a committed posting receipt only after the transaction succeeds.

The UI must await the coordinator and show success only from a committed receipt. Failures must be explicit and retry-safe. The local snapshot repository may remain as a preview/demo adapter, but must not masquerade as authoritative multi-tenant GL storage.

## Safe implementation sequence

1. Inspect the host LocalDBService source, encryption/key management, storage backend, transaction guarantees and existing deployed data.
2. Trace every caller of the receivable/payable/period-close service methods and every consumer of postedLedgerProvider, combinedLedgerProvider, markPosted and the legacy ledger provider.
3. Agree tenant + legal-entity scope and the host durable transaction port.
4. Add a coordinator contract and in-memory tests first; then implement the host durable adapter with idempotency, period concurrency, audit and outbox.
5. Migrate the manual journal screen and financial service consumers through the coordinator, preserving explicit preview/test adapters.
6. Add failure-injection tests proving that no approval is marked posted if ledger commit fails, duplicate retries return the same committed receipt, and concurrent same-source commands produce one posting.
7. Only then remove or isolate the demo ledger path and introduce exact Money into the persisted posting contract with versioned legacy readers.

## Acceptance gates

- M1-B scanner unit tests pass and workflow produces JSON + Markdown + Finance edge/persistence artifacts.
- Host LocalDB source/key-management and deployed-data compatibility are reviewed.
- All posting-service callers and ledger/approval consumers are traced.
- Tenant/legal-entity identity and transaction boundary are approved.
- Tests cover durable commit failure, duplicate retries, concurrent requests, closed-period races, approval/ledger atomicity, reversal lineage and outbox delivery.
- UI success is based on a committed receipt, not an in-memory state mutation.

## Validation limitations

- Source inspection only; no local checkout, Dart formatter/analyzer, Flutter tests or runtime database tests were run.
- M1-B run 48955006822 was observed failing at the scanner regression test; artifact generation was skipped.
- The host LocalDBService package is outside the tracked Alhambra source tree inspected here.
