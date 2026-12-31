import 'package:alhambra_commerce_cart_domain/alhambra_commerce_cart_domain.dart';
import 'package:test/test.dart';

void main() {
  group('CartLineSnapshot', () {
    test('rejects non-positive quantities', () {
      expect(
        () => CartLineSnapshot(
          id: 'line-1', productId: 'product-1', quantity: 0),
        throwsArgumentError,
      );
    });

    test('copies attributes into an immutable map', () {
      final source = <String, String>{'size': 'large'};
      final line = CartLineSnapshot(
        id: 'line-1', productId: 'product-1',
        quantity: 2, attributes: source,
      );
      source['size'] = 'small';
      expect(line.attributes['size'], 'large');
      expect(() => line.attributes['color'] = 'blue', throwsUnsupportedError);
    });
  });

  group('CartSnapshot', () {
    test('rejects duplicate line IDs', () {
      final first = CartLineSnapshot(
        id: 'line-1', productId: 'product-1', quantity: 1);
      final second = CartLineSnapshot(
        id: 'line-1', productId: 'product-2', quantity: 1);
      expect(
        () => CartSnapshot(id: 'cart-1', lines: [first, second], revision: 0),
        throwsArgumentError,
      );
    });

    test('copies lines and exposes empty and count projections', () {
      final source = <CartLineSnapshot>[];
      final cart = CartSnapshot(id: 'cart-1', lines: source, revision: 3);
      source.add(CartLineSnapshot(
        id: 'line-1', productId: 'product-1', quantity: 1));
      expect(cart.isEmpty, isTrue);
      expect(cart.lineCount, 0);
      expect(
        () => cart.lines.add(CartLineSnapshot(
          id: 'line-2', productId: 'product-2', quantity: 1)),
        throwsUnsupportedError,
      );
    });

    test('rejects negative revisions', () {
      expect(
        () => CartSnapshot(id: 'cart-1', lines: const [], revision: -1),
        throwsArgumentError,
      );
    });
  });

  test('commands require positive quantities and stable idempotency keys', () {
    expect(
      () => CartAddLineCommand(
        productId: 'product-1', quantity: 0,
        expectedRevision: 0, idempotencyKey: 'key-1'),
      throwsArgumentError,
    );
    expect(
      () => CartClearCommand(expectedRevision: 0, idempotencyKey: ' '),
      throwsArgumentError,
    );
  });

  test('command attributes are immutable copies', () {
    final attrs = <String, String>{'color': 'navy'};
    final command = CartAddLineCommand(
      productId: 'product-1', quantity: 1,
      expectedRevision: 0, idempotencyKey: 'request-1',
      attributes: attrs,
    );
    attrs['color'] = 'red';
    expect(command.attributes['color'], 'navy');
  });
}
