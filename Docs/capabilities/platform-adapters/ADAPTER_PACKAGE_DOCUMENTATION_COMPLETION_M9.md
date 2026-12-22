# Adapter package documentation completion M9

**Status:** documentation added; package and native verification are not
claimed by this milestone.

## Scope

This milestone adds package-level guides for the five documentation gaps
recorded by the [M8 host-adoption audit](ADAPTER_INTEGRATION_HOST_ADOPTION_AUDIT_M8.md):

| Package | Contract / implementation | Focused test |
| --- | --- | --- |
| `alhambra_data_prefs` | `KeyValueStore` via SharedPreferences | `test/shared_prefs_key_value_store_test.dart` |
| `alhambra_data_file_local` | `FileStore` via path_provider and dart:io | `test/local_file_store_test.dart` |
| `alhambra_network` | Pure-Dart transport-neutral networking contracts | `test/alhambra_network_test.dart`, `test/sse_frame_parser_test.dart` |
| `alhambra_network_dio` | `NetworkClient` and `SseClient` via Dio | `test/dio_network_client_test.dart`, `test/dio_sse_client_test.dart` |
| `alhambra_network_connectivity` | `ConnectivityMonitor` via connectivity_plus | `test/connectivity_plus_monitor_test.dart` |

Each package README records its actual public entrypoint, construction path,
host ownership, lifecycle where applicable, limitations and focused test
command. The platform-adapters landing page links all five guides.

## Source-backed boundaries

- Preferences is a string key/value adapter. It is not secure storage,
  transactional storage, a tenant partitioning policy or a sync engine.
- Local files use the host application's documents directory. The current
  implementation composes paths from reference IDs and names; it is not an
  authorization or path-traversal defense. IDs are timestamp/counter based,
  not cryptographic or cross-process uniqueness guarantees.
- `alhambra_network` is pure Dart and transport neutral. A configured
  `NetworkClientConfig` does not construct a transport; hosts select a
  concrete implementation.
- The Dio adapter applies configured interceptors and optional retries, but
  does not make retries safe by itself. Server-enforced idempotency and
  operation semantics remain host/backend responsibilities. SSE reconnect
  and credential refresh are not provided by `DioSseClient`.
- Connectivity signals indicate the presence/absence of an interface as
  reported by the upstream plugin. They do not prove internet, DNS or backend
  reachability. The monitor must be disposed by its host.

## Verification boundary

The guides identify focused package test files and commands. This PR changes
documentation only; it does not execute Dart/Flutter tests, device integration
tests, simulator runs or a production host. In particular, the existing
connectivity package test explicitly does not exercise real platform events.
The SharedPreferences Android integration fixture is not evidence of a
successful current device run.

Do not promote a platform to verified based only on a manifest SDK constraint,
upstream plugin support table, test fixture or workflow definition. Record
the exact CI run, Flutter/Dart version, OS and runner/device for each
native verification claim.

## Non-goals

- No package, API, dependency, SDK constraint, source code or runtime behavior
  changes.
- No generic adapter registry, service locator, storage bootstrap or network
  manager.
- No duplicated domain schemas, tenant policy, auth/session lifecycle or
  application-level retry policy.
- No claim that all adapters or all platforms are production ready.
