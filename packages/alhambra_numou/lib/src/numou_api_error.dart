import 'package:alhambra_network/alhambra_network.dart';

/// Stable client-side classification of an HTTP response from Numou.
///
/// The server response body is deliberately not copied into this model:
/// deployments may return validation details or sensitive diagnostics in it.
/// Decode capability-specific error details only through an explicit,
/// endpoint-owned decoder.
enum NumouApiErrorKind {
  unauthenticated,
  forbidden,
  notFound,
  conflict,
  rateLimited,
  server,
  client,
  unexpected,
}

/// Safe, transport-neutral summary of an unsuccessful Numou response.
final class NumouApiError {
  const NumouApiError({
    required this.kind,
    required this.statusCode,
    this.requestId,
    this.retryAfter,
  });

  final NumouApiErrorKind kind;
  final int statusCode;
  final String? requestId;

  /// Raw Retry-After header value. Hosts may parse either delta-seconds or
  /// HTTP-date according to their platform policy.
  final String? retryAfter;

  factory NumouApiError.fromResponse(NetworkResponse<Object?> response) {
    final status = response.statusCode;
    final kind = switch (status) {
      401 => NumouApiErrorKind.unauthenticated,
      403 => NumouApiErrorKind.forbidden,
      404 => NumouApiErrorKind.notFound,
      409 => NumouApiErrorKind.conflict,
      429 => NumouApiErrorKind.rateLimited,
      >= 500 => NumouApiErrorKind.server,
      >= 400 => NumouApiErrorKind.client,
      _ => NumouApiErrorKind.unexpected,
    };
    return NumouApiError(
      kind: kind,
      statusCode: status,
      requestId: _header(response.headers, 'x-request-id') ??
          _header(response.headers, 'x-correlation-id'),
      retryAfter: _header(response.headers, 'retry-after'),
    );
  }

  static String? _header(Map<String, String> headers, String name) {
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() == name) return entry.value;
    }
    return null;
  }
}

/// Exception wrapper for callers that choose fail-fast response handling.
final class NumouApiException implements Exception {
  const NumouApiException(this.error);

  final NumouApiError error;

  @override
  String toString() =>
      'NumouApiException(${error.kind}, HTTP ${error.statusCode})';
}

/// Throws [NumouApiException] for a non-2xx response, without exposing its
/// potentially sensitive response body.
void requireNumouSuccess(NetworkResponse<Object?> response) {
  if (!response.isSuccess) {
    throw NumouApiException(NumouApiError.fromResponse(response));
  }
}
