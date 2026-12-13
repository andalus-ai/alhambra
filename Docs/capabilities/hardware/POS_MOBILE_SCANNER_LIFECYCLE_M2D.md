# POS mobile scanner lifecycle race hardening M2d

## Scope

This milestone hardens the host composition against an asynchronous camera startup
that overlaps an app lifecycle transition. A permission dialog or native camera
initialization may remain pending while the app becomes inactive or paused.

## Change

- Track whether the host is currently resumed.
- If startup completes after the host leaves the foreground, stop the scanner
  before presenting an active scanning state.
- Keep resume passive: returning to the foreground never starts capture.
- Add a deterministic widget test with a gated fake scanner startup. The test
  pauses the app while startup is pending, releases startup, and verifies that
  capture is stopped and the host remains paused.

## Validation boundary

The regression test is added to the existing POS mobile host test suite and is
covered by the existing `Commerce POS Mobile Host` workflow. That workflow also
compiles generated Android and iOS simulator host apps.

At the time this milestone was prepared, the previously recorded workflow runs
for M2c were still queued. This document does not claim those runs passed, nor
does it claim physical Android/iOS device validation. Device permission,
backgrounding, camera contention and cleanup checks remain required before
production rollout.

## Ownership

The POS host owns app lifecycle and permission UX. The mobile adapter owns
camera-driver serialization and resource release. This change adds no device
registry, plugin manager, permission framework or platform-specific domain API.
