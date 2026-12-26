# alhambra_numou

Optional, pure-Dart Numou Platform client adapter for Alhambra applications.

## Responsibility

This package composes the existing `alhambra_network` transport contract with
Numou's versioned REST route namespace. It provides a small typed request facade
for GET, POST, PUT, PATCH and DELETE, including query parameters, request
headers, decoders and POST idempotency keys.

It deliberately does not:

- implement HTTP, token storage, token refresh, or socket lifecycle; retry decisions compose with `alhambra_network`;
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
- `alhambra_identity` — Alhambra's existing identity/session contracts.

No Flutter dependency is required.

## Authentication and session integration (M1)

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

Numou's security and identity contracts distinguish identity verification,
tenant selection and tenant-bound access. This Alhambra package does not
implement password verification, MFA, token issuance or provider-specific
federation. Interactive sign-in and provider-specific refresh/revocation remain
with the configured identity integration.

Identity/session restoration is not tenant selection or authorization. Do not
derive roles, organization membership, permissions or trusted tenant context
from unverified client state. Numou validates access credentials and resolves
verified request context and policy server-side.

### Authentication composition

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

## Tenant selection (M2)

Numou documents the tenant-selection routes under `/api/v2`:

- `GET /api/v2/auth/tenants` discovers active tenant memberships for the
  authenticated identity.
- `POST /api/v2/auth/tenant-exchange` submits a tenant selection; Numou
  rechecks active membership before issuing tenant-bound access credentials.

Compose the adapter with a v2 client:

```dart
final v2Client = NumouClient(
  network: networkClient,
  apiPrefix: '/api/v2',
);
final tenantSelection = NumouTenantSelectionClient(client: v2Client);

final tenants = await tenantSelection.discoverTenants(
  decoder: decodeTenantDiscoveryResponse,
);
final exchanged = await tenantSelection.exchangeTenant(
  request: encodeTenantExchangeRequest(selectedTenantId),
  decoder: decodeTenantExchangeResponse,
);
```

The request and response codecs are intentionally supplied by the host. The
public implementation notes establish the route and server-side membership
recheck, but do not yet provide a separately versioned public DTO artifact.
This package therefore does not invent JSON field names or claim a generated
wire model. Use the exact schema published by the deployed Numou identity API.

A tenant-selection credential is restricted by Numou to tenant discovery and
exchange; it is not a business API credential. The client adapter does not add
an `X-Tenant-ID` header, infer a tenant from local state, or treat a selected
tenant ID as proof of membership. The tenant-bound access credential returned
by Numou is the credential used for subsequent requests. Server-side
authorization remains mandatory for every protected operation.

## Tenant context lifecycle (M3)

M3 adds `NumouTenantContextManager` and the `NumouTenantContextStore` port.
The host calls `activate` only after it has successfully decoded and validated
Numou's tenant-exchange response. The manager stores the display/cache context
and the server-issued tenant-bound access/refresh credentials through one
atomic persistence operation.

The store contract is deliberately strict:

- `activate` atomically replaces tenant metadata and both credentials;
- `read` remains compatible with `NumouAuthTokenProvider`;
- `clear` removes tenant metadata and credentials together;
- implement `NumouVersionedTokenStore.writeIfCurrent` as an atomic compare-and-set so an old in-flight refresh cannot overwrite a newer tenant's credentials.
- production implementations use secure storage and must not log token values.

Tenant context metadata is non-authoritative. It may partition local caches or
drive navigation, but it is never sent as a tenant header and never grants
membership or permissions. The active credential returned by Numou is the
authority for subsequent API calls.

Call `beginSwitch` before starting the tenant-exchange request. It clears the
previous local context and returns a revision ticket. Pass that ticket to
`activate` with the validated exchange result; a late response from an older
switch is rejected. `clear` also invalidates outstanding tickets. Writes are
serialized, and versioned token compare-and-set prevents an older in-flight
refresh from overwriting a newly activated tenant credential.

`currentContext` returns null if the credential is absent or expired. Hosts
must still handle server-side revocation, 401/403 responses and refresh failures
by clearing or reselecting context as appropriate.

### Workspace boundary

Alhambra's existing `alhambra_workspace` package owns generic workspace
lifecycle, versioning, review and publication behavior. It is not the same
concept as an authenticated Numou tenant context. Numou's current public
repository does not yet expose a verified workspace-context REST contract for
this adapter, so M3 does not invent workspace discovery, membership or
switching routes. A future workspace adapter must reuse the existing Alhambra
workspace contracts and wait for a published Numou API schema.

## API reliability and observability (M4)

M4 builds on the shared `alhambra_network` transport rather than introducing a
second HTTP stack.

- `NumouApiError` maps HTTP status classes to stable client-side categories:
  unauthenticated (401), forbidden (403), not found (404), conflict (409),
  rate limited (429), server (5xx), and other client errors (4xx).
- `requireNumouSuccess` is an opt-in fail-fast helper. The default client
  behavior continues to return `NetworkResponse` so existing callers retain
  control over response handling.
- Error summaries retain status, request correlation and `Retry-After`
  metadata, but never copy arbitrary response bodies or server diagnostics.
  Capability-specific validation details require an explicit endpoint decoder.
- Retries are disabled by default. Opt in with
  the shared `ExponentialBackoffRetryPolicy` from `alhambra_network`. GET, PUT, DELETE and HEAD are treated
  as replay-safe; POST and PATCH require a non-empty idempotency key before a
  retry can occur. Authentication and authorization failures are not in the
  default transient status set. Numeric delta-seconds `Retry-After` values are honored; HTTP-date values are returned to the caller without an automatic retry when the adapter cannot safely parse them.
- Pass `requestId` to any client method to propagate `X-Request-ID`, unless
  the caller already supplied that header. The optional observer receives
  metadata-only `NumouRequestEvent` values (method, path, status, duration,
  retry count and correlation ID), never headers, query values, tokens, bodies
  or exception messages. Observer failures are isolated from API execution.

Example:

```dart
final client = NumouClient(
  network: networkClient,
  retryPolicy: const ExponentialBackoffRetryPolicy(),
  observer: (event) => telemetry.record(event),
);

final response = await client.post<Map<String, Object?>>(
  'orders',
  body: encodedOrder,
  idempotencyKey: operationId,
  requestId: correlationId,
  decoder: decodeOrder,
);
if (!response.isSuccess) {
  final error = NumouApiError.fromResponse(
    NetworkResponse<Object?>(
      statusCode: response.statusCode,
      headers: response.headers,
    ),
  );
  // Map the normalized category to application-owned UI state.
}
```

Retries cannot make a non-idempotent operation safe. Hosts must generate and
persist operation-scoped idempotency keys for replayable mutations and ensure
the server enforces their semantics. A client-side key alone is not a
substitute for server-side idempotency.

## Contract governance and compatibility (M5)

The Numou repository currently does not expose a checked-in, versioned OpenAPI
or JSON Schema artifact for the identity tenant-selection DTOs. The adapter
therefore does not generate request/response classes, guess JSON property names,
or add a schema-discovery endpoint.

M5 adds `NumouContractCatalog` as a host-owned compatibility boundary for
capability adapters once their schemas are published:

- Register each reviewed schema artifact with a stable, namespaced
  `contractId`, owning capability, semantic contract version and provenance
  (`source`).
- Keep contracts independently composable: an application registers only the
  capabilities it uses.
- Each generated adapter declares its minimum required contract version.
  Compatibility requires the same major version and a registered version that
  is equal or newer.
- Duplicate contract IDs are rejected; missing, older and major-incompatible
  contracts produce explicit incompatibility results.
- The catalog is local build/runtime metadata. It does not contact Numou, infer
  server versions from `/api/v1` or `/api/v2`, or claim that the deployed
  server has advertised a schema version.

Example:

```dart
final contracts = NumouContractCatalog([
  NumouContractDescriptor(
    contractId: 'identity.tenant-selection',
    capability: 'identity',
    version: const NumouContractVersion(1, 0, 0),
    source: 'schemas/identity/tenant-selection.yaml',
  ),
]);

final compatibility = contracts.check(
  const NumouContractRequirement(
    contractId: 'identity.tenant-selection',
    minimumVersion: NumouContractVersion(1, 0, 0),
  ),
);
if (!compatibility.compatible) {
  throw StateError(compatibility.reason);
}
```

The sample source path is illustrative and is not a claim that this schema
artifact already exists in Numou. Once Numou publishes an authoritative
OpenAPI/JSON Schema artifact, the next integration step is to pin its immutable
revision, generate DTOs/codecs per capability, and run CI compatibility checks
against that artifact. Until then, existing tenant-selection codecs remain
host-provided.


## Tenant switch orchestration (M6)

M6 adds `NumouTenantSwitcher` to coordinate the already separate tenant
selection client and context manager without taking ownership of Numou's wire
schema or credential issuance.

The host supplies:
- `encodeRequest`, which encodes the selected tenant using the deployed
  tenant-exchange request contract;
- `decodeResponse`, which validates the successful response and returns a
  `NumouTenantExchange` containing the server-issued tenant-bound credentials
  and non-authoritative local context metadata;
- a `NumouTenantContextManager` backed by an atomic secure store.

The switcher clears the previous local context before making the exchange,
preserves the original `NetworkResponse`, activates only successful decoded
results, checks that the decoded tenant matches the requested tenant, and
relies on the context manager's revision ticket to reject late responses from
older switches. Failed HTTP responses do not reactivate the old context;
transport and decoder exceptions propagate after the old context has been
cleared.

```dart
final switcher = NumouTenantSwitcher(
  client: tenantSelection,
  contextManager: tenantContextManager,
);

final result = await switcher.switchTenant(
  tenantId: selectedTenantId,
  encodeRequest: encodeTenantExchangeRequest,
  decodeResponse: decodeTenantExchangeResponse,
  idempotencyKey: switchOperationId,
  requestId: correlationId,
);

if (!result.isSuccess || !result.activated) {
  // Keep the app in tenant selection / recovery state.
}
```

This is orchestration, not an authorization boundary. Numou still verifies
active membership and issues the tenant-bound credential. The host decoder
must not synthesize credentials or trust client-supplied tenant claims. Use
platform secure storage for credentials and keep tenant IDs out of
authorization headers.


## Secure identity composition (M7)

M7 reuses Alhambra's existing storage and identity packages instead of adding a
second credential vault or session model:

- `alhambra_data` owns the pure-Dart `SecureStore` contract.
- `alhambra_data_secure` provides `FlutterSecureStoreAdapter`, backed by
  `flutter_secure_storage` and the platform Keychain/Keystore.
- `alhambra_identity` owns the existing `IdentityProvider` and `Session`
  contracts.
- `alhambra_identity_oauth` remains the general OAuth token-provider
  implementation; `alhambra_numou` provides the Numou-specific adapter.

The optional `NumouSecureTenantContextStore` composes the existing
`SecureStore` contract and stores the tenant metadata and token set in one
versioned secure record. It implements the Numou token and tenant-context
store ports, including a serialized compare-and-set refresh write.

A Flutter host that already depends on `alhambra_data_secure` can compose it
without making this pure-Dart package depend on Flutter:

```dart
import 'package:alhambra_data_secure/alhambra_data_secure.dart';
import 'package:alhambra_numou/alhambra_numou.dart';

final secureStore = const FlutterSecureStoreAdapter();
final tenantStore = NumouSecureTenantContextStore(
  secureStore: secureStore,
);
final tenantContextManager = NumouTenantContextManager(
  store: tenantStore,
);
final tokenProvider = NumouAuthTokenProvider(
  tokenStore: tenantStore,
  tokenRefresher: oidcRefreshClient,
);
final sessionProvider = NumouSessionProvider(
  sessionStore: sessionStore, // Host-owned Session codec and persistence.
  sessionRevoker: oidcSessionRevoker,
  tokenStore: tenantStore,
);

// Register tokenProvider with alhambra_network's AuthInterceptor.
// Register sessionProvider with the existing Alhambra identity composition.
// Pass tenantContextManager to NumouTenantSwitcher.
```

The host must share one `NumouSecureTenantContextStore` instance throughout
the application isolate. The existing `SecureStore` interface provides
single-key operations, not a cross-isolate/process transaction primitive.
This adapter serializes operations within its instance and writes one envelope
key; it does not claim cross-process compare-and-set. Hosts with multiple
concurrent writers or isolates must provide a coordinated implementation of
`NumouTenantContextStore` with a durable atomic CAS primitive.

The tenant envelope is versioned. Unknown or malformed records fail closed
with a format error; the adapter does not silently discard credentials or
attempt to guess a migration. Future envelope changes require an explicit
versioned migration. The secure record is never suitable for logging,
analytics, crash reports or ordinary preferences.

### Refresh and tenant-switch lifecycle

- A refresh writes only if the stored access token still matches the token
  observed before the refresh request.
- Tenant activation replaces the tenant metadata and tenant-bound tokens in
  one envelope write.
- Clearing the context removes the envelope, so a refresh that subsequently
  attempts CAS cannot recreate the cleared tenant state.
- Remote revocation remains the responsibility of the injected identity
  provider; local sign-out must still clear local credentials if revocation
  fails.
- Server-side membership and authorization remain authoritative. The local
  tenant metadata is never an authorization claim.


## Auth lifecycle race guarantees (M8)

Token refresh now requires a `NumouVersionedTokenStore` whenever a refresh
token is present. A plain `NumouTokenStore` is still sufficient for read-only
access-token use or a session with no refresh token, but it cannot safely
persist a refreshed credential. The provider fails closed instead of falling
back to an unconditional write.

The compare-and-set operation must compare the credential observed before the
network refresh with the credential currently stored. If sign-out clears the
record or tenant switching installs another tenant's token while the refresh
request is in flight, the late refresh result is discarded.

Sign-out attempts both local session and token clears even when reading the
session snapshot or remote revocation fails. It then rethrows the first
observed failure so callers can report it; remote revocation failure must not
leave local credentials active.

### Platform validation gate

The pure-Dart adapter tests validate envelope serialization and lifecycle
ordering. The existing `alhambra_data_secure` unit tests use a fake
`FlutterSecureStorage`; they do not prove real Android/iOS Keychain/Keystore
behavior. Before production rollout, the host app must run device-level checks
on supported Android and iOS versions for:

- write, read, overwrite and delete of the versioned tenant envelope;
- app restart and process termination while credentials are present;
- tenant switch and sign-out while a refresh request is in flight;
- Keychain/Keystore accessibility while the device is locked, according to
  the host's selected security policy;
- backup/restore and reinstall behavior, ensuring credentials are not
  restored into an invalid session;
- plugin/platform upgrade and migration behavior.

Do not mark the platform storage gate as passed based solely on fake-backed
unit tests or a successful Dart package test run.
## Production identity composition (M7)

Use Alhambra's existing `alhambra_identity` contracts; do not add another
principal or session model. For tenant-aware applications, use one shared
`NumouTenantContextStore` instance for `NumouTenantContextManager`,
`NumouAuthTokenProvider` and `NumouSessionProvider`. Its atomic
`writeIfCurrent` prevents a delayed old-tenant refresh from overwriting
credentials installed by a tenant switch, and its `clear` must remove both
credentials and tenant metadata during sign-out.

The package does not ship a platform secure-storage implementation. Hosts
must implement the store using Keychain/Keystore or an approved equivalent,
and test atomic writes, device lock/unlock, backup/migration and process-death
recovery. See [the production composition guide](../../docs/integrations/numou-identity-composition.md).

M7 adds integration tests for refresh-versus-switch races, sign-out after
remote revocation failure, and expired tenant credentials.


## Tenant-scoped request lifecycle guard (M13)

For operations whose results must not be applied after a tenant switch or
sign-out, capture a lease from the shared context manager and wrap the complete
request/decode operation:

```dart
final lease = await tenantContextManager.captureRequestLease();
if (lease == null) {
  throw StateError('An active tenant session is required.');
}

final guard = NumouTenantRequestGuard(
  contextManager: tenantContextManager,
);
final response = await guard.run(
  lease: lease,
  operation: () => numouClient.get<MyDto>(
    'capability/resource',
    decoder: decodeMyDto,
  ),
);

// Only consume/apply response after guard.run has returned successfully.
```

The guard validates the tenant generation before dispatch and after the
operation completes. A result that crosses a tenant switch or local sign-out
raises `NumouStaleTenantRequestException` instead of being returned to the
caller. Capture a fresh lease for each independently initiated operation.

This is an opt-in result-consumption guard. It does not cancel an in-flight
transport, undo a server-side mutation, revoke a credential already attached
to a request, or establish authorization. Hosts may additionally cancel or
drain their tenant-scoped work during lifecycle changes; Numou remains the
server-side authorization authority.


## Tenant-scoped application operations (M15)

`NumouTenantRequestGuard.runCurrent` is the preferred convenience boundary for a
single tenant-scoped remote operation. It captures a fresh lease from the
shared `NumouTenantContextManager`, validates it before dispatch and after the
complete request/decode future, and passes the lease to the operation for
tenant-partitioned local cache or repository keys:

```dart
final guard = NumouTenantRequestGuard(
  contextManager: tenantContextManager,
);

final response = await guard.runCurrent(
  operation: (lease) async {
    final result = await numouClient.get<MyDto>(
      'capability/resources',
      decoder: decodeMyDto,
    );

    // If caching is needed, partition locally with lease.tenantId.
    // Never send it as an authorization claim.
    return result;
  },
);

// Apply response to visible application state only after runCurrent succeeds.
```

If there is no active, unexpired tenant-bound credential, the operation is
not dispatched and `NumouTenantContextUnavailableException` is thrown. If the
tenant changes or the session is cleared before the operation completes,
`NumouStaleTenantRequestException` is thrown and the result must not be
published to application state.

This helper deliberately does not implement or decorate `alhambra_data`'s
generic `Repository`/`SyncRepository` contracts: those abstractions also cover
local-only and offline-first operations, which do not all require a remote
tenant lease. Wrap only the remote tenant-protected portion of a repository
operation. Keep local cache partitioning explicit, and never use the lease's
tenant ID as a request authorization header or substitute for Numou server
authorization.

The helper does not cancel transport work or reverse server-side mutations.
Hosts may separately cancel/drain tenant-scoped work during tenant changes or
sign-out.


## Tenant cache lifecycle (M20)

`NumouTenantCacheLifecycle` connects tenant-context invalidation to the existing `alhambra_data.PartitionedCache` contract without making the generic cache depend on identity or Numou.

Compose one shared lifecycle callback with the tenant context manager:

```dart
final tenantCacheLifecycle = NumouTenantCacheLifecycle(
  cache: persistentPartitionedCache,
);
final tenantContextManager = NumouTenantContextManager(
  store: tenantStore,
  onTenantInvalidated: tenantCacheLifecycle.invalidateTenant,
);
```

The manager reads the previous context, clears the secure tenant envelope, and then asks the lifecycle adapter to clear exactly that tenant namespace. Both cleanup operations are attempted; the first failure is surfaced after cleanup attempts finish. A cache-clear failure does not restore old credentials or reactivate the previous tenant. A context-read failure still attempts credential clearing but cannot identify a namespace to invalidate, so the host must surface the cleanup error and apply its own recovery policy.

For sign-out, pass the same manager to `NumouSessionProvider`:

```dart
final sessionProvider = NumouSessionProvider(
  sessionStore: sessionStore,
  sessionRevoker: oidcSessionRevoker,
  tokenStore: tenantStore,
  tenantContextManager: tenantContextManager,
);
```

Sign-out clears the tenant manager (and its namespace callback) as well as attempting the token-store clear independently. Remote revocation failure does not skip local cleanup. The tenant cache adapter never clears global entries or another tenant's namespace.

The host must derive namespace IDs from the trusted, server-validated tenant context. Namespaces are local partitioning, not authorization or encryption. This lifecycle invalidates cache entries on explicit tenant switch and sign-out; it does not imply that all app caches are tenant-owned. Global, user-scoped and device-scoped caches need their own explicit ownership policy.


### Tenant cache ownership inside a shared namespace (M21)

Use the tenant ID from the active, server-validated local context as the
partition namespace, then give each capability its own stable key scope:

```dart
final tenantCache = CacheNamespace(
  cache: partitionedCache,
  namespace: lease.tenantId,
);
final ordersCache = CacheKeyScope(
  cache: tenantCache,
  scope: 'commerce.orders',
);
final contactsCache = CacheKeyScope(
  cache: tenantCache,
  scope: 'crm.contacts',
);
```

Pass capability services only their `CacheKeyScope` view. Keep the parent
`CacheNamespace` at the tenant composition boundary and wire the same
`PartitionedCache` into `NumouTenantCacheLifecycle`; tenant switch/sign-out
then invalidates every capability scope in that tenant with one namespace
clear. Feature-level cache views intentionally expose no clear operation.

Use stable, unique capability identifiers and never include tokens or other
secrets in namespace/scope names. These identifiers partition local data only;
Numou server-side authentication and authorization remain authoritative.