import 'package:alhambra_network/alhambra_network.dart';

/// Retry decision boundary for Numou requests.
///
/// A policy cannot make an unsafe operation retryable: [NumouClient] first
/// checks HTTP method safety and requires an idempotency key for POST/PATCH.
abstract interface class NumouRetryPolicy {
  bool shouldRetry({
    required NetworkRequest request,
    required int retryCount,
    int? statusCode,
    Object? error,
  });

  Duration delay({required int retryCount});
}

/// Bounded exponential backoff for transient HTTP and transport failures.
final class NumouExponentialBackoffRetryPolicy implements NumouRetryPolicy {
  const NumouExponentialBackoffRetryPolicy({
    this.maxRetries = 2,
    this.initialDelay = const Duration(milliseconds: 300),
    this.maxDelay = const Duration(seconds: 5),
    this.retryableStatusCodes = const {408, 425, 429, 500, 502, 503, 504},
  }) : assert(maxRetries >= 0);

  final int maxRetries;
  final Duration initialDelay;
  final Duration maxDelay;
  final Set<int> retryableStatusCodes;

  @override
  bool shouldRetry({
    required NetworkRequest request,
    required int retryCount,
    int? statusCode,
    Object? error,
  }) {
    if (retryCount >= maxRetries || !_isReplaySafe(request)) return false;
    if (statusCode != null) return retryableStatusCodes.contains(statusCode);
    // Retry only normalized transport failures, never decoder/programming
    // errors or arbitrary exceptions.
    return error is NetworkException;
  }

  @override
  Duration delay({required int retryCount}) {
    final exponent = retryCount.clamp(0, 30).toInt();
    final milliseconds = (initialDelay.inMilliseconds * (1 << exponent))\n        .clamp(0, maxDelay.inMilliseconds)\n        .toInt();
    return Duration(
      milliseconds: milliseconds.clamp(0, maxDelay.inMilliseconds),
    );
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
}
