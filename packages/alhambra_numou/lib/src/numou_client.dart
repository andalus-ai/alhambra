import 'package:alhambra_network/alhambra_network.dart';

/// A thin, transport-independent client for the versioned Numou REST API.
///
/// Authentication, token refresh, TLS, retries and transport lifecycle remain
/// responsibilities of the injected [NetworkClient] and its host composition.
/// This package does not establish tenant membership or authorization.
final class NumouClient {
  NumouClient({
    required NetworkClient network,
    this.apiPrefix = '/api/v1',
  }) : _network = network {
    _validatePrefix(apiPrefix);
  }

  final NetworkClient _network;

  /// Versioned API prefix. Defaults to Numou's `/api/v1` route namespace.
  final String apiPrefix;

  Future<NetworkResponse<T>> get<T>(
    String path, {
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    T Function(Object? body)? decoder,
  }) =>
      _send<T>(RequestMethod.get, path, query: query, headers: headers, decoder: decoder);

  Future<NetworkResponse<T>> post<T>(
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    String? idempotencyKey,
    T Function(Object? body)? decoder,
  }) =>
      _send<T>(RequestMethod.post, path, body: body, query: query, headers: headers,
          idempotencyKey: idempotencyKey, decoder: decoder);

  Future<NetworkResponse<T>> put<T>(
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    T Function(Object? body)? decoder,
  }) =>
      _send<T>(RequestMethod.put, path, body: body, query: query, headers: headers, decoder: decoder);

  Future<NetworkResponse<T>> patch<T>(
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    T Function(Object? body)? decoder,
  }) =>
      _send<T>(RequestMethod.patch, path, body: body, query: query, headers: headers, decoder: decoder);

  Future<NetworkResponse<T>> delete<T>(
    String path, {
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    T Function(Object? body)? decoder,
  }) =>
      _send<T>(RequestMethod.delete, path, query: query, headers: headers, decoder: decoder);

  Future<NetworkResponse<T>> _send<T>(
    RequestMethod method,
    String path, {
    Object? body,
    Map<String, Object?> query = const {},
    Map<String, String> headers = const {},
    String? idempotencyKey,
    T Function(Object? body)? decoder,
  }) {
    final normalizedPath = _normalizePath(path);
    return _network.send<T>(
      NetworkRequest(
        method: method,
        path: '$apiPrefix/$normalizedPath',
        headers: Map.unmodifiable(headers),
        query: Map.unmodifiable(query),
        body: body,
        idempotencyKey: idempotencyKey,
      ),
      decoder: decoder,
    );
  }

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
