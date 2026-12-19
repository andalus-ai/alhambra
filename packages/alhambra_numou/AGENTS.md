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
- Do not couple this package to Alhambra UI, plugin runtime, app routing,
  persistence implementations or product-specific module bundles.
- Keep capability adapters separately composable; do not make all Numou
  capabilities mandatory.
- Never persist or log credentials, raw request bodies or raw server exceptions.
- Add contract tests for serialization, status handling, idempotency and
  authorization-context propagation before claiming an integration is complete.
