# alhambra_numou contributor instructions

- Keep this package pure Dart and optional.
- Reuse `alhambra_network` and `alhambra_identity`; do not add a second HTTP stack or identity model.
- Keep refresh-token persistence behind `NumouTokenStore`; production hosts must use platform secure storage, never plain preferences.
- Keep OAuth/OIDC token exchange, login, MFA and revocation provider-specific behind injected ports unless Numou publishes stable public endpoint contracts.
- Never log tokens or treat decoded client claims as authorization.
- Keep Numou endpoint DTOs aligned to published, versioned REST contracts.
- Do not infer or send tenant, actor, organization or workspace identifiers as
  authorization. Trusted scope and authentication are established by the host
  and enforced by Numou.
- The v2 tenant-selection route adapter may target only the documented
  `GET auth/tenants` and `POST auth/tenant-exchange` routes. Construct its
  `NumouClient` with `apiPrefix: '/api/v2'`.
- Keep tenant-selection request/response codecs injected until Numou publishes
  a separately versioned DTO/schema artifact. Do not guess JSON field names.
- Never add a client-controlled `X-Tenant-ID` or equivalent header as proof of
  membership, tenant binding or authorization.
- Treat tenant-selection credentials as discovery/exchange-only. Numou's
  server-side filter and verifier remain authoritative; the Alhambra client
  must not claim to enforce this boundary.
- `NumouTenantContextStore.activate` must atomically persist context metadata
  and the server-issued tenant-bound credentials. `clear` must clear both.
- Implement `NumouVersionedTokenStore.writeIfCurrent` as an atomic compare-and-set.
  A refresh started under an old access token must never overwrite credentials
  installed by a tenant switch.
- Keep tenant context metadata non-authoritative; it is for local display/cache
  partitioning only and must never be interpreted as membership or permission.
- Do not write selected tenant IDs into request headers as authorization scope.
- A tenant context may be activated only after a successful, validated Numou
  tenant-exchange response. Call `beginSwitch` before starting exchange and pass
  its revision ticket to `activate`; stale exchange responses must be rejected.
  Never synthesize tenant-bound tokens locally.
- Keep the existing `alhambra_workspace` lifecycle model separate from the
  authenticated tenant context. Do not invent workspace API routes or DTOs.
- Do not couple this package to Alhambra UI, plugin runtime, app routing,
  persistence implementations or product-specific module bundles.
- Keep capability adapters separately composable; do not make all Numou
  capabilities mandatory.
- Never persist or log credentials, raw request bodies or raw server exceptions.
- Add contract tests for serialization, status handling, idempotency and
  authorization-context propagation before claiming an integration is complete.

- Keep API error classification transport-neutral and do not guess Numou
  error-envelope fields. Never copy raw error bodies or server exception text
  into generic diagnostics; endpoint-owned decoders may expose validated,
  safe fields explicitly.
- Preserve the existing `NetworkResponse` return behavior. Fail-fast handling
  must remain opt-in through `requireNumouSuccess` or an equivalent explicit
  API.
- Retries are opt-in. Never retry POST/PATCH unless a non-empty
  idempotency key is present, and never retry authentication/authorization
  failures by default. Keep retry decisions bounded and testable.
- Correlation IDs may be propagated as request metadata. Observability events
  must exclude authorization headers, tokens, query values, request/response
  bodies and raw exception messages. Telemetry callback failures must not break
  application requests.
- Do not duplicate retry, timeout, interceptor or HTTP transport infrastructure
  already owned by `alhambra_network`; compose with its contracts.

- Do not generate DTOs or claim schema compatibility without an authoritative,
  pinned Numou OpenAPI/JSON Schema artifact. Search the owning capability
  repository for the current published schema before adding endpoint models.
- Keep generated contract versions distinct from REST route versions such as
  `/api/v1` and `/api/v2`. Do not infer a schema version from a URL prefix.
- Use stable, capability-scoped contract identifiers and keep each adapter
  optional. A host should register only the contracts required by its selected
  capability set.
- Treat the M5 `NumouContractCatalog` as local metadata only; it does not
  discover server capabilities or prove the deployed server's schema version.
- Pin schema provenance to an immutable artifact revision before code
  generation. Generated DTOs/codecs belong to the capability that owns the
  contract; do not centralize unrelated capability models in this package.

- Use `NumouTenantSwitcher` when coordinating tenant selection with local
  context activation. Do not duplicate its begin-switch, response-validation,
  stale-ticket or activation sequence in product UI code.
- The switcher must clear the previous local tenant context before exchange,
  activate only on a successful decoded Numou response, require the decoded
  tenant ID to match the selected tenant, and preserve stale-response
  rejection through `NumouTenantContextManager`.
- A transport or decoder exception after switch initiation must not restore
  the previous context. Propagate the failure and let the host present recovery
  or tenant-selection UI.
- Keep request/response codecs host-provided until an authoritative,
  versioned Numou schema artifact is published. Never synthesize server-issued
  access or refresh credentials in the switcher or its decoder.

- Reuse `alhambra_data`'s `SecureStore` contract and the existing
  `alhambra_data_secure` Flutter adapter. Do not add a second Keychain,
  Keystore or secure-storage abstraction.
- Reuse `alhambra_identity`'s `IdentityProvider` and `Session` contracts;
  do not create a parallel identity/session domain.
- Use `NumouSecureTenantContextStore` when a single-isolate host can share
  one store instance. It writes tenant metadata and credentials as one
  versioned secure envelope and serializes operations within that instance.
- Do not claim cross-isolate or cross-process atomicity from `SecureStore`.
  Multi-writer hosts must supply a coordinated `NumouTenantContextStore`
  with durable atomic compare-and-set semantics.
- Never split a tenant envelope into independent writes for tenant metadata,
  access token and refresh token. Unknown envelope versions and malformed
  records must fail closed; migrations must be explicit and versioned.
- Keep `alhambra_numou` pure Dart. Flutter hosts may compose
  `FlutterSecureStoreAdapter` from `alhambra_data_secure` at the application
  boundary; do not add a Flutter dependency to this package.
- Share one tenant store instance between `NumouAuthTokenProvider`,
  `NumouSessionProvider` and `NumouTenantContextManager` so refresh,
  sign-out and tenant switching operate on the same credential record.

- Token refresh must use `NumouVersionedTokenStore.writeIfCurrent`; never
  fall back to unconditional token writes after a network refresh. If a
  refresh token exists but the store lacks compare-and-set, fail closed.
- Sign-out must attempt both session and credential clearing even when session
  reading or remote revocation fails. Preserve and surface the first failure
  only after all local cleanup attempts have completed.
- Add race tests for refresh completion after tenant replacement and after
  sign-out. A late refresh must not resurrect cleared credentials.
- Fake-backed secure-storage unit tests are not evidence of real Android
  Keystore or iOS Keychain behavior. Keep device-level storage, restart,
  locked-device, backup/restore and upgrade checks as explicit release gates.
- Do not claim that a client can retract an access token already handed to an
  in-flight HTTP request. Hosts should cancel or drain tenant-scoped requests
  during sign-out and tenant changes; server-side authorization remains final.
- For tenant-aware production composition, use one shared
  `NumouTenantContextStore` instance for the auth token provider, session
  provider and tenant context manager. Its `writeIfCurrent` must be an atomic
  compare-and-set; never implement it as an unprotected read-then-write.
- `NumouTenantContextStore.clear` must atomically clear both credentials and
  tenant metadata. When sign-out uses this shared store, a remote revocation
  failure must not preserve local credentials or tenant context.
- Do not add a platform secure-storage implementation to this pure-Dart
  package. Host/platform adapters own Keychain/Keystore and must verify
  process-death recovery, device lock/unlock and backup/migration behavior.
- Keep identity/session models sourced from `alhambra_identity`; do not add
  duplicate principal, session, login-state or role models.


- Use `NumouTenantRequestGuard` for opt-in tenant-scoped result consumption.
  Capture a lease from the shared `NumouTenantContextManager` before starting
  an operation and wrap the complete transport/decode operation; apply its
  result to application state only after the guard returns successfully.
- Tenant request leases are local generation markers, never credentials or
  authorization claims. A tenant switch or `clear()` invalidates earlier
  leases. Capture a new lease for each independently initiated operation.
- Do not claim the request guard cancels transport work or reverses server-side
  effects. Keep host cancellation/draining as a separate lifecycle concern and
  retain Numou server-side authorization as the security boundary.
- Do not duplicate the guard in `alhambra_network` or add cancellation APIs
  there without a separate transport-wide design; this adapter-level guard
  intentionally protects result consumption for Numou tenant-scoped work.


- Prefer `NumouTenantRequestGuard.runCurrent` for one independently
  initiated tenant-protected remote operation. It captures a fresh lease,
  checks it before dispatch and after the complete request/decode future, and
  exposes the lease only for local tenant partitioning inside the operation.
- Do not wrap the entire generic `alhambra_data` `Repository` or
  `SyncRepository` abstraction: those contracts include local-only and
  offline-first work. Guard only the remote tenant-protected portion of a
  repository operation, and publish its result only after the guard succeeds.
- Treat `NumouTenantContextUnavailableException` as a missing local tenant
  session and `NumouStaleTenantRequestException` as an obsolete result to
  discard. Neither exception is a server authorization decision.
- Never use `NumouTenantRequestLease.tenantId` as an authorization header,
  membership proof or permission input. Numou remains authoritative.


- Tenant-owned cache data must use `alhambra_data.PartitionedCache` / `CacheNamespace`; never emulate scoped invalidation with global `Cache.clear`.
- Wire `NumouTenantCacheLifecycle.invalidateTenant` to the shared `NumouTenantContextManager.onTenantInvalidated` callback when the host needs automatic tenant cache cleanup.
- Tenant switching and manager clear must attempt secure context/credential clearing and previous-tenant cache invalidation without restoring old credentials when cache cleanup fails. Surface cleanup failures after all cleanup attempts.
- Pass the same `NumouTenantContextManager` to `NumouSessionProvider` in tenant-aware hosts so sign-out invalidates the active tenant cache namespace. Keep the token-store clear as an independent cleanup attempt.
- Cache namespace IDs are local partition metadata derived from trusted context, never authorization claims, encryption keys or proof of membership. Never clear global or unrelated tenant namespaces during tenant lifecycle transitions.
- If the previous tenant context cannot be read, credential clearing must still be attempted; do not guess a namespace. Surface the failure so the host can apply a recovery policy.

- Treat the tenant cache namespace as the tenant-wide invalidation boundary.
  Give each capability a stable, unique CacheKeyScope inside that namespace;
  do not invent ad-hoc key prefixes or share owner scopes across unrelated
  capabilities.
- Feature services should receive only their CacheKeyScope view. Keep the
  enclosing CacheNamespace at the tenant composition/lifecycle boundary so
  feature code cannot clear the whole tenant partition.
- CacheKeyScope is a key-ownership convention, not authorization or a
  security boundary. Keep the @alhambra-scope: key prefix reserved within
  the wrapped cache view, and never put secrets in scope identifiers.
- Keep global, user/device and tenant cache ownership explicit. Never use an
  unscoped global cache for tenant-owned values, and never call global
  Cache.clear() for tenant lifecycle cleanup.