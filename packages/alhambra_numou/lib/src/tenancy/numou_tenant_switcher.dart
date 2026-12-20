import 'package:alhambra_network/alhambra_network.dart';

import '../auth/numou_token_set.dart';
import 'numou_tenant_context.dart';
import 'numou_tenant_context_manager.dart';
import 'numou_tenant_selection_client.dart';

/// A validated, decoded tenant-exchange result.
///
/// The host supplies the decoder because Numou has not published a separately
/// versioned tenant-selection DTO artifact. Values must come from a successful
/// response from Numou, never from locally synthesized credentials.
final class NumouTenantExchange {
  const NumouTenantExchange({
    required this.context,
    required this.tokens,
  });

  final NumouTenantContext context;
  final NumouTokenSet tokens;
}

/// Outcome of one tenant-switch attempt.
///
/// [response] preserves the original transport response, including status and
/// safe headers. [activated] is true only when a successful response contained
/// a decoded exchange and the context manager accepted its revision ticket.
final class NumouTenantSwitchResult {
  const NumouTenantSwitchResult({
    required this.response,
    required this.activated,
  });

  final NetworkResponse<NumouTenantExchange> response;
  final bool activated;

  bool get isSuccess => response.isSuccess;
}

/// Orchestrates tenant selection, exchange and local context activation.
///
/// The switcher does not authenticate the caller, verify membership, or issue
/// credentials. Numou remains authoritative for all three. The host provides
/// request/response codecs and an atomically backed [NumouTenantContextManager].
final class NumouTenantSwitcher {
  const NumouTenantSwitcher({
    required NumouTenantSelectionClient client,
    required NumouTenantContextManager contextManager,
  })  : _client = client,
        _contextManager = contextManager;

  final NumouTenantSelectionClient _client;
  final NumouTenantContextManager _contextManager;

  /// Selects [tenantId] and activates only the credentials returned by Numou.
  ///
  /// The old local context is cleared before the exchange begins. A failed
  /// response, missing decoded payload, or superseded switch never activates
  /// a context. If transport or decoding throws, the old context remains
  /// cleared and the error is propagated to the caller.
  ///
  /// The decoder must validate the deployed response contract and construct
  /// [NumouTenantExchange] only from the server-issued tenant-bound tokens.
  Future<NumouTenantSwitchResult> switchTenant({
    required String tenantId,
    required Object? Function(String tenantId) encodeRequest,
    required NumouTenantExchange Function(Object? body) decodeResponse,
    Map<String, String> headers = const {},
    String? idempotencyKey,
    String? requestId,
  }) async {
    if (tenantId.trim().isEmpty) {
      throw ArgumentError.value(tenantId, 'tenantId', 'Must not be empty.');
    }

    final revision = await _contextManager.beginSwitch();
    final response = await _client.exchangeTenant<NumouTenantExchange>(
      request: encodeRequest(tenantId),
      decoder: decodeResponse,
      headers: headers,
      idempotencyKey: idempotencyKey,
      requestId: requestId,
    );

    if (!response.isSuccess) {
      return NumouTenantSwitchResult(response: response, activated: false);
    }

    final exchange = response.data;
    if (exchange == null) {
      return NumouTenantSwitchResult(response: response, activated: false);
    }

    if (exchange.context.tenantId != tenantId) {
      throw FormatException(
        'Decoded tenant context does not match the requested tenant.',
      );
    }

    final activated = await _contextManager.activate(
      switchRevision: revision,
      context: exchange.context,
      tenantBoundTokens: exchange.tokens,
    );
    return NumouTenantSwitchResult(
      response: response,
      activated: activated,
    );
  }
}
