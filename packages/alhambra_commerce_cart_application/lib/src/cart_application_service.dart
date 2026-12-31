import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:alhambra_commerce_cart_domain/alhambra_commerce_cart_domain.dart';

import 'cart_application_port.dart';
import 'cart_execution_scope.dart';

/// Coordinates trusted authorization, canonical fingerprints and atomic writes.
final class CartApplicationService {
  CartApplicationService({
    required CartAuthorizationPort authorization,
    required CartTransactionPort transactions,
    required CartIdGenerator ids,
  }) : _authorization = authorization,
       _transactions = transactions,
       _ids = ids;

  final CartAuthorizationPort _authorization;
  final CartTransactionPort _transactions;
  final CartIdGenerator _ids;

  Future<CartSnapshot> read({
    required CartExecutionScope scope,
    required CartQueryPort query,
  }) async {
    if (!await _authorization.canRead(scope: scope)) {
      throw const CartAuthorizationDenied('read');
    }
    return query.readCurrent(
      scope: CartQueryScope(
        tenantId: scope.tenantId,
        workspaceId: scope.workspaceId,
        principalId: scope.principalId,
      ),
    );
  }

  Future<CartSnapshot> addLine({
    required CartExecutionScope scope,
    required CartAddLineCommand command,
  }) async {
    if (!await _authorization.canAddLine(
      scope: scope,
      productId: command.productId,
      variantId: command.variantId,
    )) {
      throw const CartAuthorizationDenied('addLine');
    }
    return _transactions.addLine(
      scope: scope,
      command: command,
      payloadFingerprint: _fingerprint([
        'cart.add-line.v1',
        command.productId,
        command.variantId ?? '',
        command.quantity.toString(),
        command.expectedRevision.toString(),
        ..._attributes(command.attributes),
      ]),
      newLineId: _ids.nextId('cart-line'),
      auditId: _ids.nextId('cart-audit'),
      eventId: _ids.nextId('cart-event'),
    );
  }

  Future<CartSnapshot> updateLineQuantity({
    required CartExecutionScope scope,
    required CartUpdateLineQuantityCommand command,
  }) async {
    if (!await _authorization.canUpdateLine(
      scope: scope,
      lineId: command.lineId,
    )) {
      throw const CartAuthorizationDenied('updateLineQuantity');
    }
    return _transactions.updateLineQuantity(
      scope: scope,
      command: command,
      payloadFingerprint: _fingerprint([
        'cart.update-line-quantity.v1',
        command.lineId,
        command.quantity.toString(),
        command.expectedRevision.toString(),
      ]),
      auditId: _ids.nextId('cart-audit'),
      eventId: _ids.nextId('cart-event'),
    );
  }

  Future<CartSnapshot> removeLine({
    required CartExecutionScope scope,
    required CartRemoveLineCommand command,
  }) async {
    if (!await _authorization.canRemoveLine(
      scope: scope,
      lineId: command.lineId,
    )) {
      throw const CartAuthorizationDenied('removeLine');
    }
    return _transactions.removeLine(
      scope: scope,
      command: command,
      payloadFingerprint: _fingerprint([
        'cart.remove-line.v1',
        command.lineId,
        command.expectedRevision.toString(),
      ]),
      auditId: _ids.nextId('cart-audit'),
      eventId: _ids.nextId('cart-event'),
    );
  }

  Future<CartSnapshot> clear({
    required CartExecutionScope scope,
    required CartClearCommand command,
  }) async {
    if (!await _authorization.canClear(scope: scope)) {
      throw const CartAuthorizationDenied('clear');
    }
    return _transactions.clear(
      scope: scope,
      command: command,
      payloadFingerprint: _fingerprint([
        'cart.clear.v1',
        command.expectedRevision.toString(),
      ]),
      auditId: _ids.nextId('cart-audit'),
      eventId: _ids.nextId('cart-event'),
    );
  }

  static List<String> _attributes(Map<String, String> values) {
    final keys = values.keys.toList()..sort();
    return [for (final key in keys) key, values[key]!];
  }

  static String _fingerprint(List<String> fields) {
    final canonical = fields.map((v) => '${v.length}:$v').join('|');
    return 'sha256:v1:${sha256.convert(utf8.encode(canonical))}';
  }
}
