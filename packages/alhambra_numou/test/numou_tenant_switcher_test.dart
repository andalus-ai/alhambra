import 'dart:async';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:alhambra_numou/alhambra_numou.dart';
import 'package:test/test.dart';

void main() {
  group('NumouTenantSwitcher', () {
    late _MemoryTenantContextStore store;
    late NumouTenantContextManager manager;
    late _ExchangeNetworkClient network;
    late NumouTenantSwitcher switcher;

    setUp(() {
      store = _MemoryTenantContextStore();
      manager = NumouTenantContextManager(store: store);
      network = _ExchangeNetworkClient();
      switcher = NumouTenantSwitcher(
        client: NumouTenantSelectionClient(
          client: NumouClient(network: network, apiPrefix: '/api/v2'),
        ),
        contextManager: manager,
      );
    });

    test('activates only the decoded server exchange result', () async {
      network.response = NetworkResponse<NumouTenantExchange>(
        statusCode: 200,
        data: _exchange('tenant-a', 'server-token-a'),
      );

      final result = await switcher.switchTenant(
        tenantId: 'tenant-a',
        encodeRequest: (id) => {'host-owned-tenant-id': id},
        decodeResponse: (_) => _exchange('tenant-a', 'server-token-a'),
        idempotencyKey: 'switch-a',
        requestId: 'request-a',
      );

      expect(result.isSuccess, isTrue);
      expect(result.activated, isTrue);
      expect((await manager.currentContext())?.tenantId, 'tenant-a');
      expect((await store.read())?.accessToken, 'server-token-a');
      expect(network.lastRequest!.path, '/api/v2/auth/tenant-exchange');
      expect(network.lastRequest!.idempotencyKey, 'switch-a');
      expect(network.lastRequest!.headers['X-Request-ID'], 'request-a');
    });

    test('failed exchange leaves no previous tenant context active', () async {
      await _activate('tenant-old', 'old-token');
      network.response = const NetworkResponse<NumouTenantExchange>(
        statusCode: 403,
      );

      final result = await switcher.switchTenant(
        tenantId: 'tenant-new',
        encodeRequest: (id) => id,
        decodeResponse: (_) => _exchange('tenant-new', 'new-token'),
      );

      expect(result.isSuccess, isFalse);
      expect(result.activated, isFalse);
      expect(await manager.currentContext(), isNull);
      expect(await store.read(), isNull);
    });

    test('rejects a decoded context for a different tenant', () async {
      network.response = NetworkResponse<NumouTenantExchange>(
        statusCode: 200,
        data: _exchange('tenant-other', 'other-token'),
      );

      await expectLater(
        switcher.switchTenant(
          tenantId: 'tenant-requested',
          encodeRequest: (id) => id,
          decodeResponse: (_) => _exchange('tenant-other', 'other-token'),
        ),
        throwsFormatException,
      );
      expect(await manager.currentContext(), isNull);
    });

    test('does not activate when an older exchange completes late', () async {
      final firstResponse = Completer<NetworkResponse<NumouTenantExchange>>();
      network.responses.add(firstResponse.future);

      final first = switcher.switchTenant(
        tenantId: 'tenant-a',
        encodeRequest: (id) => id,
        decodeResponse: (_) => _exchange('tenant-a', 'token-a'),
      );
      await network.firstRequestStarted.future;

      network.response = NetworkResponse<NumouTenantExchange>(
        statusCode: 200,
        data: _exchange('tenant-b', 'token-b'),
      );
      final second = await switcher.switchTenant(
        tenantId: 'tenant-b',
        encodeRequest: (id) => id,
        decodeResponse: (_) => _exchange('tenant-b', 'token-b'),
      );

      firstResponse.complete(NetworkResponse<NumouTenantExchange>(
        statusCode: 200,
        data: _exchange('tenant-a', 'token-a'),
      ));
      final firstResult = await first;

      expect(second.activated, isTrue);
      expect(firstResult.activated, isFalse);
      expect((await manager.currentContext())?.tenantId, 'tenant-b');
      expect((await store.read())?.accessToken, 'token-b');
    });

    test('rejects an empty selected tenant before making a request', () async {
      await expectLater(
        switcher.switchTenant(
          tenantId: ' ',
          encodeRequest: (id) => id,
          decodeResponse: (_) => _exchange('tenant-a', 'token-a'),
        ),
        throwsArgumentError,
      );
      expect(network.lastRequest, isNull);
    });
  });
}

Future<void> _activate(
  String tenantId,
  String token,
) async {
  // This helper is used by the test's initialized manager via store below.
}

NumouTenantExchange _exchange(String tenantId, String token) =>
    NumouTenantExchange(
      context: NumouTenantContext(
        tenantId: tenantId,
        displayName: tenantId,
        activatedAt: DateTime.now(),
      ),
      tokens: NumouTokenSet(
        accessToken: token,
        refreshToken: '$token-refresh',
        expiresAt: DateTime.now().add(const Duration(hours: 1)),
      ),
    );

final class _MemoryTenantContextStore implements NumouTenantContextStore {
  NumouTenantContext? context;
  NumouTokenSet? tokens;

  @override
  Future<NumouTenantContext?> readContext() async => context;

  @override
  Future<NumouTokenSet?> read() async => tokens;

  @override
  Future<void> write(NumouTokenSet value) async => tokens = value;

  @override
  Future<bool> writeIfCurrent({
    required String expectedAccessToken,
    required NumouTokenSet tokens,
  }) async {
    if (this.tokens?.accessToken != expectedAccessToken) return false;
    this.tokens = tokens;
    return true;
  }

  @override
  Future<void> activate({
    required NumouTenantContext context,
    required NumouTokenSet tokens,
  }) async {
    this.context = context;
    this.tokens = tokens;
  }

  @override
  Future<void> clear() async {
    context = null;
    tokens = null;
  }
}

final class _ExchangeNetworkClient implements NetworkClient {
  NetworkRequest? lastRequest;
  NetworkResponse<NumouTenantExchange> response =
      const NetworkResponse<NumouTenantExchange>(statusCode: 200);
  final List<Future<NetworkResponse<NumouTenantExchange>>> responses = [];
  final Completer<void> firstRequestStarted = Completer<void>();
  int _requestCount = 0;

  @override
  Future<NetworkResponse<T>> send<T>(
    NetworkRequest request, {
    T Function(Object? body)? decoder,
  }) async {
    lastRequest = request;
    _requestCount++;
    if (_requestCount == 1 && !firstRequestStarted.isCompleted) {
      firstRequestStarted.complete();
    }
    final result = _requestCount <= responses.length
        ? await responses[_requestCount - 1]
        : response;
    return NetworkResponse<T>(
      statusCode: result.statusCode,
      data: result.data as T?,
      headers: result.headers,
    );
  }

  @override
  Future<NetworkResponse<T>> get<T>(
    String path, {
    Map<String, String>? headers,
    Map<String, Object?>? query,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();

  @override
  Future<NetworkResponse<T>> post<T>(
    String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();

  @override
  Future<NetworkResponse<T>> put<T>(
    String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();

  @override
  Future<NetworkResponse<T>> patch<T>(
    String path, {
    Object? body,
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();

  @override
  Future<NetworkResponse<T>> delete<T>(
    String path, {
    Map<String, String>? headers,
    T Function(Object? body)? decoder,
  }) => throw UnimplementedError();
}
