import 'dart:async';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:ky_kitchen/ky_kitchen.dart';

/// Adapts Alhambra's generic SSE stream into Kitchen wake-up notifications.
///
/// The endpoint and headers must already be authorized/configured by the host.
/// This adapter does not parse ticket payloads, trust scope values from the
/// server message body, or advance durable cursors. Every SSE frame only wakes
/// the Kitchen session, which reconciles from the scoped durable journal.
final class SseKitchenTicketWakeupPort implements KitchenTicketSyncWakeupPort {
  SseKitchenTicketWakeupPort({
    required SseClient client,
    required Uri endpoint,
    required String trustedScopeId,
    Map<String, String> headers = const {},
    DateTime Function()? clock,
  }) : _client = client,
       _endpoint = endpoint,
       trustedScopeId = trustedScopeId,
       _headers = Map.unmodifiable(headers),
       _clock = clock ?? DateTime.now {
    if (endpoint.scheme != 'https' && endpoint.scheme != 'http') {
      throw ArgumentError.value(
        endpoint,
        'endpoint',
        'Expected an HTTP(S) URI.',
      );
    }
    if (endpoint.userInfo.isNotEmpty) {
      throw ArgumentError.value(
        endpoint,
        'endpoint',
        'Credentials must not be embedded in the URI.',
      );
    }
    if (trustedScopeId.trim().isEmpty ||
        trustedScopeId != trustedScopeId.trim()) {
      throw ArgumentError.value(trustedScopeId, 'trustedScopeId');
    }
  }

  final SseClient _client;
  final Uri _endpoint;
  final Map<String, String> _headers;
  final DateTime Function() _clock;
  @override
  final String trustedScopeId;

  @override
  Stream<KitchenTicketSyncWakeup> watchWakeups({
    required String trustedScopeId,
  }) {
    if (trustedScopeId != this.trustedScopeId) {
      throw ArgumentError(
        'SSE Kitchen transport is bound to another trusted scope.',
      );
    }
    return _client
        .connect(_endpoint.toString(), headers: _headers)
        .map(
          (event) => KitchenTicketSyncWakeup(
            trustedScopeId: this.trustedScopeId,
            transportEventId: event.id,
            receivedAt: _clock(),
          ),
        );
  }
}
