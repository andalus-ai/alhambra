import '../cart_snapshot.dart';
import '../commands/cart_add_line_command.dart';
import '../commands/cart_clear_command.dart';
import '../commands/cart_remove_line_command.dart';
import '../commands/cart_update_line_quantity_command.dart';

/// Host-authorized Cart mutation boundary.
/// Implementations atomically check expectedRevision and enforce authorization.
/// Identical idempotency-key/payload replays return the original result; key
/// reuse with a different canonical payload is rejected. Audit/outbox guarantees
/// belong to the application and persistence adapter, not this interface.
abstract interface class CartCommandPort {
  Future<CartSnapshot> addLine(CartAddLineCommand command);
  Future<CartSnapshot> updateLineQuantity(
    CartUpdateLineQuantityCommand command,
  );
  Future<CartSnapshot> removeLine(CartRemoveLineCommand command);
  Future<CartSnapshot> clear(CartClearCommand command);
}
