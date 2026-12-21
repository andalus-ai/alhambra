# Security, trust and recovery guidance

Security rules apply to every package, UI contribution, adapter, plugin and host. Client-side presentation is never an authority boundary.

## Identity and authorization

- Authorization must deny by default. Missing tenant context, membership/role repositories, membership, role, permission or required audit persistence must never become an allow.
- A client-supplied principal type or organization scope is not proof of identity or authority. Hosts establish principals and scopes from trusted authentication and resource-ownership data.
- `SystemPrincipal` is a public in-process marker, not an unforgeable credential. Construct it only inside trusted host infrastructure and grant narrow explicit permissions.
- Capability declarations, plugin metadata, navigation visibility and UI role flags are not authorization. The owning backend checks every privileged action.
- In-memory identity repositories are test/reference adapters, not production persistence.
- A synchronous audit callback is not durable audit. Use an awaitable audit sink and require it where policy mandates persisted audit.
- The host supplies authenticated request context. Never treat caller-supplied tenant, actor, organization or workspace IDs as identity, membership or authorization. Numou remains authoritative for its access decisions.
- OAuth/OIDC flows are delegated to injected provider ports; tokens remain in platform secure storage.

## Plugin lifecycle and side effects

Plugin code can perform side effects. Changes to lifecycle, activation, revocation, installation or recovery require explicit failure analysis.

- Validate plugin IDs, capability IDs, versions, dependencies and lifecycle preconditions.
- Capability negotiation is not authorization; a declaration is not a permission grant.
- Do not invoke plugin code during discovery, negotiation, planning or read-only reconciliation.
- Recovery planning is read-only. Recovery execution requires an explicit host decision.
- Never automatically retry an ambiguous side effect because a checkpoint or journal says starting, stopping, pending or failed. Inspect authoritative runtime and external state.
- Use stable operation and idempotency identifiers. A new attempt needs a new operation identity and fresh approval where applicable.
- In-memory stores are test/reference implementations only. Do not claim crash durability, cross-process safety or exactly-once effects unless the concrete adapter guarantees them.
- Durable stores document atomicity, uniqueness, concurrency, ordering, retention and recovery.
- Outbox delivery is at-least-once unless a stronger end-to-end protocol is proven. Consumers deduplicate with stable event IDs.
- Fence leased worker acknowledgements with unique lease tokens and reject stale tokens.
- Never persist credentials, tokens, arbitrary plugin payloads, raw exception messages or secrets in checkpoints, journals, audit events or diagnostics. Use sanitized summaries and stable codes.

## Navigation compatibility

- Route aliases are explicit host-owned compatibility configuration, never plugin-controlled metadata or URL input.
- Keep aliases exact, context-scoped, bounded and one-step. Reject duplicate sources and never chain aliases.
- After migration, revalidate the canonical destination against the live contribution owner and trusted active context/workspace.
- An alias is not authorization or proof of plugin ownership. Preserve unavailable/not-found for unresolved routes.

## Secure storage

- Keep `alhambra_data_secure` a thin optional adapter over the shared `SecureStore` contract; platform policy belongs to the consuming host.
- Inject explicitly configured `FlutterSecureStorage`; do not silently add app-wide manifest, entitlement, backup or biometric policy inside the adapter.
- Treat secure-store read/decryption errors as failures, not empty sessions. Never silently reset/delete credentials or enable destructive reset-on-error behavior.
- Fail closed on malformed, incomplete or unsupported tenant envelopes and preserve original bytes. Never auto-delete, reset or rewrite credentials after decode failure.
- Treat envelope version as a storage-format version, distinct from API contract versions. Add versioned fixtures and interrupted-migration tests before a new format.
- Keep deserialization errors typed and free of secret material. Never log serialized envelopes or tokens.
- Revalidate exact upstream API/options and migration behavior against the locked plugin version before upgrades. Do not claim backup, device-lock, reinstall, cross-device migration or hardware-backed guarantees without corresponding evidence.

## Canonical references

- [Identity and authorization security](../IDENTITY_AUTHORIZATION_SECURITY.md)
- [Secure storage configuration policy M10](../SECURE_STORAGE_CONFIGURATION_POLICY_M10.md)
- [Secure storage recovery M11](../SECURE_STORAGE_RECOVERY_M11.md)
- [Plugin revocation and recovery documents](../README.md)
