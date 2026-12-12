const posOrderSaveFailureFallback =
    'Order could not be saved online. It remains queued and can be retried.';

/// Host/application boundary for converting transport or persistence failures
/// into safe, user-facing POS outbox messages.
///
/// The domain package intentionally does not inspect Dio, HTTP, database or
/// framework exception types. Implementations own classification and
/// localization. Implementations should avoid exposing infrastructure details,
/// credentials, request payloads or raw exception text.
abstract interface class POSOrderSaveErrorMessagePolicy {
  String messageFor(
    Object? error, {
    required String fallbackMessage,
  });
}

/// Conservative default for hosts that have not supplied an error policy.
///
/// It never exposes raw exception text. The caller-provided fallback is
/// returned for every error.
final class FallbackPOSOrderSaveErrorMessagePolicy
    implements POSOrderSaveErrorMessagePolicy {
  const FallbackPOSOrderSaveErrorMessagePolicy();

  @override
  String messageFor(Object? error, {required String fallbackMessage}) {
    return fallbackMessage;
  }
}
