# F&B Kitchen sync host integration (M17)

## Status and intent

M17 is an integration-boundary audit and composition contract. It does not
claim that the standalone Alhambra application already has a production
Kitchen tenant-authentication, realtime transport, durable checkpoint or
worker implementation. The existing M16 session remains transport-neutral
and host-injected.

This milestone deliberately reuses Alhambra's public plugin/runtime contracts
instead of adding another plugin manager, service locator, identity model,
scheduler or network client.

## Reuse audit

| Existing contract | Reuse in Kitchen integration | Boundary / limitation |
|---|---|---|
| `AlhambraPlugin.activate/deactivate` | Start and stop the plugin-owned Kitchen sync session with the contribution lifecycle. | Lifecycle callbacks do not themselves authorize a tenant or provide network transport. |
| `RuntimeScope`, `PluginInstanceId`, `WorkspaceId`, `ServiceScope` | Locate plugin/workspace-scoped adapters and bind resource lifetime to the owning runtime scope. | Workspace/plugin IDs are runtime identity, not tenant identity or proof of access. |
| `ServiceDisposable`, `ScopedPluginServices`, `WorkspaceServices` | Dispose adapters and sessions when their owning scope closes. | A service container is not a durable checkpoint store. |
| `CompositionLifecycle` | Order preparation, activation, deactivation and compensation where composition is used. | Composition lifecycle diagnostics are not authorization or revocation. |
| `KitchenTicketSyncSession` | Own snapshot initialization, durable replay, wake-up notification handling and bounded catch-up. | Keep the recovery loop out of UI widgets and transport adapters. |
| `KitchenTicketSyncCheckpointPort` | Persist a checkpoint per trusted Kitchen scope; CAS each replay advancement. | Snapshot replacement is not CAS and needs a per-scope exclusive lease/lock. |
| `KitchenTicketSyncSnapshotPort` / `KitchenTicketSyncReplayPort` | Use the SQLite adapter or another host-owned durable adapter. | Every operation must enforce the same authenticated scope. |

## Required host composition

The application composition root must provide these dependencies for each
authorized Kitchen session:

1. **Authorization gate.** Resolve tenant/workspace/principal from the host's
   authenticated request/session context. Authorize access to the requested
   Kitchen board before constructing or starting the session. Never accept
   `trustedScopeId` from a route parameter, UI state, event payload or
   untrusted plugin configuration.
2. **Scope binding.** Derive one opaque, canonical trusted scope key from the
   authorized host context. Bind the replay, snapshot, checkpoint and live
   notification adapters to that same key. Runtime `WorkspaceId` and
   `PluginInstanceId` may be correlation/lifecycle inputs, but cannot replace
   tenant authorization.
3. **Durable adapters.** Supply the same-store (or contractually consistent)
   replay and atomic snapshot implementation, plus a durable checkpoint
   implementation. The optional `ky_kitchen_sqlite` store supplies the
   journal/snapshot side; the host still owns database location, access
   controls, encryption, backup and lifecycle.
4. **Snapshot-reset exclusion.** Acquire a per-trusted-scope lease/lock before
   starting recovery whenever multiple workers can target the same scope.
   Keep it through fresh snapshot application and
   `replaceCheckpointAfterSnapshot`. Release it on success, error and
   cancellation. CAS replay advancement remains required even while this
   exclusion exists.
5. **Transport.** Inject the existing host realtime stream if one is available.
   Treat incoming events as wake-up notifications only; M16 reconciles from
   the durable journal. The transport must be scope-bound and must not widen
   authorization based on event fields.
6. **Lifecycle.** Start only after authorization and adapter construction.
   On plugin deactivation, workspace close, scope disposal, logout or
   authorization revocation, stop the session, await in-flight idempotent
   application/checkpoint work, cancel the stream and dispose owned adapters.
   Do not dispose shared host services owned by another scope.
7. **Reconnect and scheduling.** Use the host's lifecycle/network scheduler
   when available. M16 intentionally contains no hidden timer or retry loop;
   stream completion or failure should trigger a host-owned reconnect policy.
8. **Observability.** Record scope-safe diagnostics (session status, replay
   cursor, recovery rounds, page-budget exhaustion, checkpoint conflict,
   transport state and failure category). Do not log credentials, raw
   authentication claims, customer data or sensitive ticket notes.

## Startup and shutdown sequence

```text
Host authenticated context
  -> authorize Kitchen board access
  -> derive trusted scope binding
  -> resolve scope-owned replay/snapshot/checkpoint/transport adapters
  -> acquire per-scope recovery lease
  -> construct KitchenTicketSyncSession
  -> start session (subscribe before snapshot/replay)
  -> release recovery lease after initial catch-up
  -> host reconnect/network events call synchronize/reconnect
  -> on revoke/deactivate/dispose: stop, await, cancel and dispose
```

The per-scope lease is required around snapshot checkpoint replacement, not
around every normal replay event. Replay checkpoint advancement remains
compare-and-set so independent workers cannot silently overwrite each other.

## Security and correctness invariants

- A cursor is a resume position, never an authorization credential.
- The trusted scope is resolved by the host for every adapter call; matching
  strings supplied by a client do not establish trust.
- A scope mismatch from any adapter is a hard failure; never fall back to a
  global or default scope.
- Do not share one session instance across tenants or workspaces.
- Snapshot ticket rows and cursor must come from one consistent committed view.
- Apply callbacks must be idempotent because delivery is at-least-once.
- Never advance a checkpoint before the corresponding event application
  succeeds.
- Do not replace an expired/missing checkpoint until the authorized snapshot
  has been applied successfully and the per-scope reset lease is held.
- Deactivation/revocation must stop future reads and notifications; UI hiding
  alone is insufficient.
- Host owns retention scheduling, transport reconnect policy, background
  execution constraints, encryption and backup/restore.

## Integration test acceptance matrix

The host adapter package/application should cover:

| Scenario | Expected result |
|---|---|
| Authorized startup | Session subscribes before snapshot/replay and reaches live or a surfaced bounded outcome. |
| Unauthorized tenant/workspace | No session starts and no snapshot, replay or checkpoint read occurs. |
| Cross-scope transport event | Event is ignored/rejected; it cannot alter another scope's board or checkpoint. |
| Process restart | Durable checkpoint resumes replay; duplicate application is harmless. |
| Network interruption | Session stops receiving notifications; host reconnects and journal replay catches up without gaps. |
| Two recovery workers | CAS prevents stale checkpoint advancement; snapshot reset is serialized by the scope lease. |
| Revocation/deactivation | Subscription is cancelled and in-flight work is awaited before owned resources are disposed. |
| Snapshot failure | Checkpoint is not replaced; next authorized recovery can retry. |
| Retention expiry | Fresh authorized snapshot is applied before checkpoint replacement. |
| Page budget exhausted | Outcome is visible and host can schedule another bounded round. |

## Explicit non-goals

M17 does not add a generic auth provider, tenant directory, websocket/SSE
client, retry scheduler, checkpoint database, distributed lock service or
new plugin runtime. No such implementation was found in the inspected public
contracts. Add a narrow host adapter only when the owning host capability and
its concrete API are identified.

## Reuse and ownership

- Kitchen owns transport-neutral synchronization orchestration and typed
  replay/snapshot contracts.
- Alhambra plugin API owns generic plugin/runtime lifecycle and service scope.
- The application host owns authenticated identity, tenant/workspace
  authorization, concrete transport, durable checkpoint storage, scope lease,
  scheduling, database lifecycle and telemetry integration.
- `ky_kitchen_sqlite` remains an optional persistence adapter, not a required
  dependency of `ky_kitchen`.
