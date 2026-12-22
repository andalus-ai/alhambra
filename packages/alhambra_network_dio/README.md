# alhambra_network_dio

Optional pure-Dart transport adapter implementing
`alhambra_network.NetworkClient` with Dio. Keep the transport-neutral
contracts in `alhambra_network`; add this package only when a host chooses Dio.

## Install and construct

```yaml
dependencies:
  alhambra_network:
    path: ../alhambra_network
  alhambra_network_dio:
    path: ../alhambra_network_dio
```

```dart
import 'package:alhambra_network/alhambra_network.dart';
import 'package:alhambra_network_dio/alhambra_network_dio.dart';

final client = DioNetworkClient(
  NetworkClientConfig(
    baseUri: Uri.parse('https://api.example.com'),
    timeoutPolicy: const TimeoutPolicy(),
  ),
);

final response = await client.get<Map<String, dynamic>>(
  '/workspaces',
  decoder: (body) => (body as Map).cast<String, dynamic>(),
);
```

The host owns construction scope and lifecycle. The adapter exposes its Dio
instance through `client.dio`; close it from the host when the client is no
longer used. Tests can inject a Dio `HttpClientAdapter` through that instance.

## Behavior and boundaries

- Applies configured request/response/error interceptors and optional retry
  policy from `NetworkClientConfig`.
- Adds `Idempotency-Key` when a request carries an idempotency key; the
  backend must independently implement and enforce the corresponding
  semantics.
- Encodes non-string, non-byte request bodies as JSON and sets the JSON
  content type. Response decoding is supplied by the caller.
- Maps Dio transport failures into status-like values in
  `NetworkResponse`; callers should not interpret those mapped values as
  proof of an HTTP response from the server.
- Retry is not universally safe. The host must choose policy according to
  operation semantics and server guarantees.
- This adapter does not provide token refresh, tenant authorization,
  connectivity guarantees, automatic request replay safety or application
  endpoint models.

## Server-sent events

`DioSseClient` implements the shared `SseClient` contract. It validates an
HTTP(S) URL, requires HTTP 200 and `text/event-stream`, and parses the event
stream. It does not reconnect automatically or refresh credentials. When a
Dio instance is injected, its owner retains lifecycle responsibility; the SSE
client cancels its request when the stream subscription ends.

## Verification

Run `dart analyze` and `dart test` from this package directory.
Focused tests: `test/dio_network_client_test.dart` and
`test/dio_sse_client_test.dart`. These use test transports/adapters; they do
not establish production endpoint availability, certificate policy, backend
compatibility or platform-specific networking behavior.
