# Layout Builder M41 — Collaboration Session Race Safety

## Goal

Harden the M40 collaboration runtime adapter against asynchronous lifecycle races without adding a vendor transport, timers, local clock or persistence dependency.

## Reuse decision

- Existing owner: `alhambra_layout_collaboration` owns the transport-neutral gateway and per-document session.
- Reuse: retain the existing gateway API, presence models, lease/fencing contracts and M40 reconnect semantics.
- Gap: async gateway completions could arrive after close/reconnect; simultaneous lease operations could race local state; close did not invalidate or drain pending work.
- New ownership: no new package or domain model. The session now owns only in-memory lifecycle epochs and per-asset operation coordination.

## Delivered

- Lifecycle epochs invalidate pending connect, refresh, publish, acquire, renew and reconnect work when superseded.
- Stream callbacks capture their epoch; callbacks from an older stream cannot mutate the current session.
- Per-asset-version operation guards reject overlapping acquire/renew/release calls.
- Late lease acquisitions are not installed after reconnect/close and are best-effort released.
- Late renewals are not installed after reconnect/close; same-owner/same-fencing-token results are best-effort released.
- Close transitions to closed immediately, rejects new work, drains in-flight operations, releases the final tracked lease set, closes streams and shares one completion future across repeated calls.
- Completer-driven tests cover duplicate acquire, late acquire during close, late connect during close and late renew during close.

## Safety boundary

These client-side guards are race prevention, not authorization. Hosts still enforce authenticated tenant/workspace scope, permission checks, authoritative expiry and fencing-token validation atomically with durable publication. Failed best-effort release relies on server-side lease expiry. No hidden timers, local clock, automatic merge or concrete transport were added.

## Validation

Tests are authored but Dart formatting, dependency resolution, analyzer and package tests have not been executed in this GitHub-only editing session.
