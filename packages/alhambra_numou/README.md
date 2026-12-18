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
