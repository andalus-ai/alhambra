import '../cart_snapshot.dart';

/// Host-authorized Cart query boundary.
/// Tenant, workspace and principal scope come from trusted host context, never
/// from caller-controlled Cart request DTOs.
abstract interface class CartQueryPort {
  Future<CartSnapshot> readCurrent();
}
