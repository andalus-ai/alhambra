# Numou identity integration and secure composition

This guide defines the production composition boundary for the optional
`alhambra_numou` adapter. It deliberately does not add a platform storage
implementation: this repository's `alhambra_identity` package owns identity
and session domain contracts, while the application host owns platform
Keychain/Keystore integration and provider-specific OAuth/OIDC operations.

## Reuse the existing identity contract

Use `alhambra_identity`'s `IdentityProvider`, `Session` and `Principal`.
Do not introduce a second Alhambra principal, session, login state or role
model in `alhambra_numou`. `NumouSessionProvider` is an adapter to that
existing contract, not an identity authority.

The host supplies:
- a `NumouSessionStore` for the serializable/restorable Alhambra session;
- a `NumouTokenStore` backed by platform secure storage;
- a `NumouTokenRefresher` that calls the configured OAuth/OIDC provider;
- a `NumouSessionRevoker` for provider-specific remote revocation.

Keep access/refresh credentials out of ordinary preferences, local database
tables, logs, analytics, crash reports and diagnostics. The pure-Dart package
contains ports only; platform-specific storage belongs in a host or dedicated
platform adapter.

## Share the tenant-aware secure store

For a tenant-aware application, implement `NumouTenantContextStore` once and
pass the same instance to both `NumouTenantContextManager` and
`NumouAuthTokenProvider` / `NumouSessionProvider`.

This is important because `NumouTenantContextStore` extends
`NumouVersionedTokenStore`:
- `activate` atomically writes tenant display/cache metadata and the
  server-issued tenant-bound credentials;
- `writeIfCurrent` atomically compares the expected access token before
  replacing refreshed credentials;
- `clear` removes both tenant metadata and credentials.

Do not create separate token stores for the auth provider and tenant manager.
That would break the compare-and-set guarantee and could leave a stale tenant
snapshot after sign-out. The store must provide atomicity across all fields
that form the active credential context.

## Refresh versus tenant-switch race

The intended lifecycle is:

1. An API request triggers a refresh using the old access/refresh pair.
2. A tenant switch starts and invalidates the old context before exchange.
3. Numou validates membership and returns the new tenant-bound credentials.
4. The shared store atomically activates the new context and credentials.
5. The old refresh completes; its `writeIfCurrent(oldAccessToken, ...)`
   comparison fails, so it cannot overwrite the new tenant credentials.

If the refresh wins before the switch's clear/activation, the switch operation
still clears or replaces that state. If the switch wins first, the stale refresh
must be rejected. Never implement `writeIfCurrent` as a read-then-write pair
without a transaction/lock/CAS primitive.

## Sign-out and revocation

Use one shared tenant-aware token store when a session sign-out must also clear
tenant context. `NumouSessionProvider.signOut` attempts remote revocation but
clears the local session and token store in `finally`, even when the provider
is offline. When that token store is the same `NumouTenantContextStore`
instance, its `clear` operation must also remove tenant metadata.

Remote revocation failure should be surfaced for diagnostics/retry policy, but
must not preserve local credentials. Do not keep a tenant context active merely
because the revocation endpoint is unavailable.

## Authorization boundaries

- A locally restored `Session` is not proof that a tenant membership is
  currently active.
- Tenant display metadata is not authorization state.
- A selected tenant ID is not proof of membership.
- Numou remains authoritative for token validation, membership, tenant binding
  and server-side authorization.
- Do not trust roles, permissions or tenant claims from unverified local data.

## Verification

The package integration tests cover:
- a delayed refresh completing after tenant activation cannot overwrite the
  new credentials;
- failed remote revocation still clears the local session, token store and
  tenant metadata when the shared store is used;
- expired tenant credentials do not produce an active local context.

Production host adapters must add platform-specific tests for secure-store
access controls, backup/migration behavior, process death during atomic writes,
device lock/unlock, and concurrent access from isolates/processes.
