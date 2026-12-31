import 'package:alhambra_commerce_cart_application/alhambra_commerce_cart_application.dart';
import 'package:alhambra_commerce_cart_domain/alhambra_commerce_cart_domain.dart';
import 'package:test/test.dart';

final class _Ids implements CartIdGenerator {
  var n = 0;
  @override
  String nextId(String purpose) => '$purpose-${n++}';
}
final class _Auth implements CartAuthorizationPort {
  _Auth(this.allowed);
  final bool allowed;
  @override
  Future<bool> canRead({required CartExecutionScope scope}) async => allowed;
  @override
  Future<bool> canAddLine({required CartExecutionScope scope,
    required String productId, required String? variantId}) async => allowed;
  @override
  Future<bool> canUpdateLine({required CartExecutionScope scope,
    required String lineId}) async => allowed;
  @override
  Future<bool> canRemoveLine({required CartExecutionScope scope,
    required String lineId}) async => allowed;
  @override
  Future<bool> canClear({required CartExecutionScope scope}) async => allowed;
}
final class _Tx implements CartTransactionPort {
  var calls = 0;
  String? fingerprint;
  String? newLineId;
  CartSnapshot _result() => CartSnapshot(id: 'cart-1', lines: const [], revision: 1);
  @override
  Future<CartSnapshot> addLine({required CartExecutionScope scope,
    required CartAddLineCommand command, required String payloadFingerprint,
    required String newLineId, required String auditId, required String eventId}) async {
    calls++; fingerprint = payloadFingerprint; this.newLineId = newLineId; return _result();
  }
  @override
  Future<CartSnapshot> updateLineQuantity({required CartExecutionScope scope,
    required CartUpdateLineQuantityCommand command, required String payloadFingerprint,
    required String auditId, required String eventId}) async {
    calls++; fingerprint = payloadFingerprint; return _result();
  }
  @override
  Future<CartSnapshot> removeLine({required CartExecutionScope scope,
    required CartRemoveLineCommand command, required String payloadFingerprint,
    required String auditId, required String eventId}) async {
    calls++; fingerprint = payloadFingerprint; return _result();
  }
  @override
  Future<CartSnapshot> clear({required CartExecutionScope scope,
    required CartClearCommand command, required String payloadFingerprint,
    required String auditId, required String eventId}) async {
    calls++; fingerprint = payloadFingerprint; return _result();
  }
}
void main() {
  final scope = CartExecutionScope(tenantId: 'tenant-1',
    workspaceId: 'workspace-1', principalId: 'user-1');
  CartAddLineCommand command(Map<String, String> attributes) => CartAddLineCommand(
    productId: 'product-1', quantity: 2, expectedRevision: 0,
    idempotencyKey: 'key-1', attributes: attributes);

  test('read forwards the complete trusted scope to the query port', () async {
    final query = _Query();
    final service = CartApplicationService(
      authorization: _Auth(true),
      transactions: _Tx(),
      ids: _Ids(),
    );
    await service.read(scope: scope, query: query);
    expect(query.receivedScope?.tenantId, 'tenant-1');
    expect(query.receivedScope?.workspaceId, 'workspace-1');
    expect(query.receivedScope?.principalId, 'user-1');
  });

  test('denied read never reaches query port', () async {
    final query = _Query();
    final service = CartApplicationService(
      authorization: _Auth(false),
      transactions: _Tx(),
      ids: _Ids(),
    );
    await expectLater(
      service.read(scope: scope, query: query),
      throwsA(isA<CartAuthorizationDenied>()),
    );
    expect(query.receivedScope, isNull);
  });

  test('denied mutation never reaches transaction port', () async {
    final tx = _Tx();
    final service = CartApplicationService(authorization: _Auth(false),
      transactions: tx, ids: _Ids());
    await expectLater(service.addLine(scope: scope,
      command: command(const {})), throwsA(isA<CartAuthorizationDenied>()));
    expect(tx.calls, 0);
  });

  test('authorized mutation delegates fingerprint and generated identifiers', () async {
    final tx = _Tx();
    final service = CartApplicationService(authorization: _Auth(true),
      transactions: tx, ids: _Ids());
    final result = await service.addLine(scope: scope,
      command: command({'size': 'large'}));
    expect(result.revision, 1);
    expect(tx.calls, 1);
    expect(tx.newLineId, 'cart-line-0');
    expect(tx.fingerprint, startsWith('sha256:v1:'));
  });

  test('attribute insertion order does not change canonical fingerprint', () async {
    final fingerprints = <String>[];
    for (final attrs in [
      {'size': 'large', 'color': 'navy'},
      {'color': 'navy', 'size': 'large'},
    ]) {
      final tx = _Tx();
      final service = CartApplicationService(authorization: _Auth(true),
        transactions: tx, ids: _Ids());
      await service.addLine(scope: scope, command: command(attrs));
      fingerprints.add(tx.fingerprint!);
    }
    expect(fingerprints[0], fingerprints[1]);
  });
}

final class _Query implements CartQueryPort {
  CartQueryScope? receivedScope;
  @override
  Future<CartSnapshot> readCurrent({required CartQueryScope scope}) async {
    receivedScope = scope;
    return CartSnapshot(id: 'cart-1', lines: const [], revision: 0);
  }
}

