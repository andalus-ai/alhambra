import 'cart_line_snapshot.dart';

/// Immutable, revisioned view of one cart.
final class CartSnapshot {
  CartSnapshot({
    required this.id,
    required Iterable<CartLineSnapshot> lines,
    required this.revision,
  }) : lines = List.unmodifiable(lines) {
    if (id.trim().isEmpty || id != id.trim()) {
      throw ArgumentError.value(id, 'id', 'Must be a stable non-empty ID.');
    }
    if (revision < 0) {
      throw ArgumentError.value(revision, 'revision', 'Must not be negative.');
    }
    final lineIds = <String>{};
    for (final line in this.lines) {
      if (!lineIds.add(line.id)) {
        throw ArgumentError('Cart line IDs must be unique: ${line.id}.');
      }
    }
  }

  final String id;
  final List<CartLineSnapshot> lines;
  /// Monotonically increasing aggregate revision for optimistic concurrency.
  final int revision;
  bool get isEmpty => lines.isEmpty;
  int get lineCount => lines.length;
}
