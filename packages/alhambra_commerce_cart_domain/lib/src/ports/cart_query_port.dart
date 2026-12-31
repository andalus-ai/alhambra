import '../cart_query_scope.dart';
import '../cart_snapshot.dart';

/// Host-authorized Cart query boundary.
/// Implementations MUST constrain the read by every supplied scope field.
/// Scope is trusted host context, never caller-controlled Cart request data.
abstract interface class CartQueryPort {
  Future<CartSnapshot> readCurrent({required CartQueryScope scope});
}
