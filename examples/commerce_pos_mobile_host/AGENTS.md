# POS Mobile Host Example Instructions

- Demonstrate host composition using the existing POS hardware ports and mobile adapter.
- The host explicitly opts into camera scanning; do not make it a default POS dependency.
- Keep camera permission prompts behind the user's explicit scan action.
- Mount exactly one scanner preview before starting capture.
- The host owns app lifecycle; never auto-resume capture on app resume.
- Stop capture on inactive, paused, hidden or detached lifecycle states.
- Dispose the scanner and cancel subscriptions when the host releases the composition.
- Never log or persist barcode values in this example.
- Do not add a second plugin manager, device registry or permission framework.
- Run formatting, analysis, widget tests and native host build checks.
- Physical-device validation is a separate release gate; never equate simulator/native compilation with camera permission or hardware validation. Record each device session using the M2e template and omit customer barcode payloads.
- Guard asynchronous scanner startup against lifecycle changes; startup completing after backgrounding must not reactivate capture.
- Fence every pending camera start with a lifecycle generation; a pause/inactive transition invalidates the start even if the app resumes before native startup completes.
- Treat a replacement composition as a new ownership generation. Pending starts, stops and scan-stream callbacks from the previous composition must never mutate the replacement host state or operate on the replacement scanner.
- Treat a scanner stream error as the end of the current scan session: invalidate pending startup, stop the captured scanner instance before showing recovery, and require a fresh user action to restart. If stop fails, never present the camera as safely idle.
- Do not assume every OS camera interruption or permission change is emitted by the barcode stream. Validate controller-state/error behavior on physical Android and iOS before implementing an adapter-specific notification contract.
- Permission changes made in system settings are revalidated on the next explicit Start; returning to foreground must never auto-start capture.
- Route user stop, lifecycle shutdown, stream-error cleanup and stale-start cleanup through one host-owned stop operation per scanner instance. Concurrent intents for the same scanner must share the in-flight native stop result; a replacement composition must never share stop ownership with its predecessor.
- If a native camera stop fails (user stop, lifecycle stop, or stream-error cleanup), latch the host into a reopen-required state: disable further Start attempts, show close/reopen guidance, and clear the latch only when a new composition is installed. Never let the adapter's cached running flag turn a failed stop into a false successful restart.

- Represent host session ownership with an explicit state (`idle`, `starting`, `scanning`, `stopping`, `paused`, `failed`, `reopen-required`) rather than independent booleans. Do not allow a new start while a native stop is pending; publish the stopping state immediately and publish paused/idle/failed only after the owning operation resolves.
- When lifecycle shutdown and stream-error cleanup overlap, they must share one native stop. After a successful shared stop, the stream error remains the visible terminal state; after a failed shared stop, reopen-required must remain latched. Cover both outcomes with gated concurrency tests.
