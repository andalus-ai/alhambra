import 'package:alhambra_network/alhambra_network.dart';

import 'numou_request_event.dart';

/// A thin, transport-independent client for the versioned Numou REST API.
///
/// Authentication, TLS and transport lifecycle remain responsibilities of
/// the injected [NetworkClient] and its host composition. Retries are opt-in
/// and guarded by HTTP replay-safety and idempotency-key checks.
final class NumouClient {
  NumouClient({
    required NetworkClient network,
    this.apiPrefix = '/api/v1',
    this.retryPolicy,
    this.observer,
  }) : _network = network {
    _validatePrefix(apiPrefix);
  }

  final NetworkClient _network;
  final RetryPolicy? retryPolicy;
  final NumouRequestObserver? observer;

  /// Versioned API prefix. Defaults to Numou's `/api/v1` route namespace.
  final String apiPrefix;

  Future<NetworkResponse<T>> get<T>(
    String path, {
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    String? requestId,
    T Function(Object? body)? decoder,
  }) => _send<T>(RequestMethod.get, path, query: query, headers: headers,
      requestId: requestId, decoder: decoder);

  Future<NetworkResponse<T>> post<T>(
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    String? idempotencyKey,
    String? requestId,
    T Function(Object? body)? decoder,
  }) => _send<T>(RequestMethod.post, path, body: body, query: query,
      headers: headers, idempotencyKey: idempotencyKey,
      requestId: requestId, decoder: decoder);

  Future<NetworkResponse<T>> put<T>(
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    String? requestId,
    T Function(Object? body)? decoder,
  }) => _send<T>(RequestMethod.put, path, body: body, query: query,
      headers: headers, requestId: requestId, decoder: decoder);

  Future<NetworkResponse<T>> patch<T>(
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    String? idempotencyKey,
    String? requestId,
    T Function(Object? body)? decoder,
  }) => _send<T>(RequestMethod.patch, path, body: body, query: query,
      headers: headers, idempotencyKey: idempotencyKey,
      requestId: requestId, decoder: decoder);

  Future<NetworkResponse<T>> delete<T>(
    String path, {
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    String? requestId,
    T Function(Object? body)? decoder,
  }) => _send<T>(RequestMethod.delete, path, query: query, headers: headers,
      requestId: requestId, decoder: decoder);

  Future<NetworkResponse<T>> _send<T>(
    RequestMethod method,
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    String? idempotencyKey,
    String? requestId,
    T Function(Object? body)? decoder,
  }) async {
    final normalizedPath = _normalizePath(path);
    final normalizedRequestId = requestId?.trim();
    if (normalizedRequestId != null && normalizedRequestId.isEmpty) {
      throw ArgumentError.value(requestId, 'requestId', 'Must not be empty.');
    }
    final requestHeaders = Map<String, String>.from(headers);
    if (normalizedRequestId != null &&
        !_containsHeader(requestHeaders, 'x-request-id')) {
      requestHeaders['X-Request-ID'] = normalizedRequestId;
    }
    final request = NetworkRequest(
      method: method,
      path: '$apiPrefix/$normalizedPath',
      headers: Map.unmodifiable(requestHeaders),
      query: Map.unmodifiable(query),
      body: body,
      idempotencyKey: idempotencyKey,
    );

    var retryCount = 0;
    while (true) {
      final startedAt = DateTime.now();
      try {
        final response = await _network.send<T>(request, decoder: decoder);
        final policy = retryPolicy;
        final retryAfterHeader = _header(response.headers, 'retry-after');
        final retryAfterSeconds = retryAfterHeader == null
            ? null
            : int.tryParse(retryAfterHeader.trim());
        final retryAfterIsUsable = retryAfterHeader == null ||
            (retryAfterSeconds != null &&
                retryAfterSeconds >= 0 &&
                retryAfterSeconds <= 86400);
        final retry = _isReplaySafe(request) &&
            retryAfterIsUsable &&
            (policy?.shouldRetry(
                  attempt: retryCount,
                  error: StateError('HTTP ${response.statusCode}'),
                  statusCode: response.statusCode,
                ) ??
                false);
        _notify(NumouRequestEvent(
          method: method,
          path: request.path,
          requestId: normalizedRequestId,
          retryCount: retryCount,
          duration: DateTime.now().difference(startedAt),
          statusCode: response.statusCode,
          retryScheduled: retry,
        ));
        if (!retry) return response;
        final delay = retryAfterSeconds != null
            ? Duration(seconds: retryAfterSeconds)
            : policy!.delay(attempt: retryCount);
        if (delay > Duration.zero) await Future<void>.delayed(delay);
        retryCount++;
      } on NetworkException catch (error) {
        final policy = retryPolicy;
        final retry = _isReplaySafe(request) &&
            (policy?.shouldRetry(
                  attempt: retryCount,
                  error: error,
                  statusCode: error.statusCode,
                ) ??
                false);
        _notify(NumouRequestEvent(
          method: method,
          path: request.path,
          requestId: normalizedRequestId,
          retryCount: retryCount,
          duration: DateTime.now().difference(startedAt),
          failed: true,
          retryScheduled: retry,
        ));
        if (!retry) rethrow;
        final delay = policy!.delay(attempt: retryCount);
        if (delay > Duration.zero) await Future<void>.delayed(delay);
        retryCount++;
      } catch (_) {
        _notify(NumouRequestEvent(
          method: method,
          path: request.path,
          requestId: normalizedRequestId,
          retryCount: retryCount,
          duration: DateTime.now().difference(startedAt),
          failed: true,
        ));
        rethrow;
      }
    }
  }

  void _notify(NumouRequestEvent event) {
    try {
      observer?.call(event);
    } catch (_) {
      // Telemetry must never change the result of an API operation.
    }
  }

  static bool _isReplaySafe(NetworkRequest request) {
    switch (request.method) {
      case RequestMethod.get:
      case RequestMethod.put:
      case RequestMethod.delete:
      case RequestMethod.head:
        return true;
      case RequestMethod.post:
      case RequestMethod.patch:
        return request.idempotencyKey?.trim().isNotEmpty ?? false;
    }
  }

  static String? _header(Map<String, String> headers, String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name) return entry.value;
    }
    return null;
  }

  static bool _containsHeader(Map<String, String> headers, String name) =>
      headers.keys.any((key) => key.toLowerCase() == name);

  static void _validatePrefix(String prefix) {
    if (!prefix.startsWith('/') ||
        prefix == '/' ||
        prefix.endsWith('/') ||
        prefix.contains('?') ||
        prefix.contains('#') ||
        prefix.split('/').any((segment) => segment == '.' || segment == '..')) {
      throw ArgumentError.value(prefix, 'apiPrefix', 'Invalid API path prefix.');
    }
  }

  static String _normalizePath(String path) {
    final normalized = path.startsWith('/') ? path.substring(1) : path;
    if (normalized.isEmpty ||
        normalized.startsWith('/') ||
        normalized.contains('?') ||
        normalized.contains('#') ||
        normalized.split('/').any(
              (segment) => segment.isEmpty || segment == '.' || segment == '..',
            )) {
      throw ArgumentError.value(path, 'path', 'Expected a relative API path.');
    }
    return normalized;
  }
}
