import 'package:alhambra_commerce_pos_domain/alhambra_commerce_pos_domain.dart';
import 'package:kaysir/services/network/rest/rest_error_util.dart';

const posOrderSaveFailureMessage =
    'Order could not be saved online. It remains queued and can be retried.';

const posOrderSyncFailureMessage =
    'Queued orders could not sync. Check the connection and retry.';

/// Legacy Kaysir/Dio adapter for the framework-neutral POS error policy.
///
/// Keep this adapter in the application layer. The POS domain package must
/// not acquire a dependency on Kaysir, Dio or transport-specific exceptions.
final class KaysirPOSOrderSaveErrorMessagePolicy
    implements POSOrderSaveErrorMessagePolicy {
  const KaysirPOSOrderSaveErrorMessagePolicy();

  @override
  String messageFor(Object? error, {required String fallbackMessage}) {
    final message =
        DioErrorUtil.safeMessage(error, fallbackMessage: fallbackMessage)
            .trim();
    if (message.isEmpty || _looksLikeInfrastructureMessage(message)) {
      return fallbackMessage;
    }

    return message;
  }
}

String friendlyPOSOrderSaveFailureMessage(
  Object? error, {
  String fallbackMessage = posOrderSaveFailureMessage,
}) {
  return const KaysirPOSOrderSaveErrorMessagePolicy().messageFor(
    error,
    fallbackMessage: fallbackMessage,
  );
}

String friendlyPOSOrderSyncFailureMessage(
  Object? error, {
  String fallbackMessage = posOrderSyncFailureMessage,
}) {
  return const KaysirPOSOrderSaveErrorMessagePolicy().messageFor(
    error,
    fallbackMessage: fallbackMessage,
  );
}

bool _looksLikeInfrastructureMessage(String message) {
  final normalized = message.toLowerCase();
  return normalized.contains('api server') ||
      normalized.contains('connection timeout') ||
      normalized.contains('receive timeout') ||
      normalized.contains('send timeout') ||
      normalized.contains('invalid status code') ||
      normalized.contains('failed host lookup') ||
      normalized.contains('connection refused');
}
