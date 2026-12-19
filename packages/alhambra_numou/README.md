# alhambra_numou

Optional, pure-Dart Numou Platform client adapter for Alhambra applications.

## Responsibility

This package composes the existing `alhambra_network` transport contract with
Numou's versioned REST route namespace. It provides a small typed request facade
for GET, POST, PUT, PATCH and DELETE, including query parameters, request
headers, decoders and POST idempotency keys.

It deliberately does not:

- implement HTTP, token storage, token refresh, retries or socket lifecycle;
- establish an authenticated principal, tenant, organization or workspace;
- treat a client-supplied tenant/actor identifier as trusted context;
- duplicate Alhambra identity, workspace, persistence or plugin-runtime contracts;
- expose Numou persistence entities or Java/Quarkus implementation classes;
- invent capability endpoints before the owning Numou REST contract is verified.

## Composition

The application host creates the transport and supplies its trusted authentication
and request-context policies. The Numou client is then injected into optional
capability adapters or application services.

```dart
final client = NumouClient(network: networkClient);

final response = await client.get<Map<String, Object?>>(
  'health',
  decoder: (value) => value! as Map<String, Object?>,
);
if (!response.isSuccess) {
  // Map status and safe error codes to application-owned UI state.
}
```

The example route is illustrative; it is not a claim that a health endpoint is
currently published by every Numou deployment.

## Capability adapters

Endpoint-specific adapters should be added only against published, versioned
contracts from their owning Numou capabilities. Keep each capability optional
and independently composable. Identity, Security and Tenancy remain separate
authorities: identity records do not authenticate a caller, membership does not
grant a role, and UI capability visibility is not authorization.

## Dependencies

- `alhambra_network` — existing transport abstraction and request/response types.

No Flutter dependency is required.


## Authentication and session integration

M1 adds adapters over Alhambra's existing identity and network contracts:

- `NumouAuthTokenProvider` implements `AuthTokenProvider` and reads/writes
  tokens through the injected `NumouTokenStore`.
- `NumouTokenRefresher` is the provider-specific OAuth/OIDC refresh boundary.
  Concurrent refresh attempts are coalesced.
- `NumouSessionProvider` implements Alhambra's `IdentityProvider`, restores
  non-expired `Session` snapshots and delegates remote revocation.
- `NumouSessionStore` and `NumouSessionRevoker` are host-provided ports.

The host must implement `NumouTokenStore` with platform secure storage
(Keychain/Keystore or an approved equivalent). Do not use ordinary preferences
or local database tables for refresh tokens. Keep tokens out of logs, analytics,
crash reports and diagnostic serialization.

### OIDC and API ownership

The Numou Security repository documents OIDC bearer-token validation at the
server boundary, including signature, issuer, audience, expiry and not-before
validation. This Alhambra package does not implement password verification,
MFA, token issuance, a login endpoint, or a token endpoint. It delegates the
interactive sign-in and provider-specific refresh/revocation protocols to the
configured OIDC integration. Add concrete HTTP flows only after Numou publishes
a versioned public endpoint contract.

Identity/session restoration is not tenant selection or authorization. Do not
derive roles, organization membership, permissions or trusted tenant context
from unverified client state. Numou validates the access token and resolves
verified request context and policy server-side.

### Composition

```dart
final tokenProvider = NumouAuthTokenProvider(
  tokenStore: secureTokenStore,
  tokenRefresher: oidcRefreshClient,
);

final sessionProvider = NumouSessionProvider(
  sessionStore: sessionStore,
  sessionRevoker: oidcSessionRevoker,
  tokenStore: secureTokenStore,
);

// Configure alhambra_network's AuthInterceptor with tokenProvider.
// Register sessionProvider as the Alhambra IdentityProvider.
```

The concrete secure-storage, OIDC and remote-revocation implementations belong
to the application host or dedicated platform adapters, not this pure-Dart
package.
