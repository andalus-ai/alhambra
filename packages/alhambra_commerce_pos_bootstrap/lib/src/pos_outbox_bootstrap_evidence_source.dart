import 'pos_outbox_bootstrap.dart';
import 'pos_outbox_bootstrap_evidence.dart';

/// Host adapter for one authoritative POS bootstrap evidence category.
///
/// Implementations must scope every lookup to [trustedScope], use trusted
/// host-owned identifiers, and return [POSOutboxBootstrapEvidenceStatus.unknown]
/// when the source is unavailable, unreadable, malformed or inconclusive.
/// Implementations must not turn I/O errors or missing permissions into
/// [POSOutboxBootstrapEvidenceStatus.absent].
abstract interface class POSOutboxBootstrapEvidenceSource {
  POSOutboxBootstrapEvidenceKind get kind;

  Future<POSOutboxBootstrapEvidenceStatus> inspect(
    POSOutboxBootstrapScope trustedScope,
  );
}

/// Collects independently readable evidence sources for diagnostics and
/// conservative classification.
///
/// Sources are invoked sequentially in their declared order. A failed source
/// is retained as unknown so other positive evidence can still identify an
/// existing store. This collector always marks its inventory non-atomic:
/// sequential reads do not create a shared lock or serializable transaction.
/// Consequently, this collector can never authorize new-store reservation.
final class POSOutboxBootstrapEvidenceCollector {
  POSOutboxBootstrapEvidenceCollector({
    required Iterable<POSOutboxBootstrapEvidenceSource> sources,
  }) : sources = List.unmodifiable(sources) {
    final seen = <POSOutboxBootstrapEvidenceKind>{};
    for (final source in this.sources) {
      if (!seen.add(source.kind)) {
        throw ArgumentError('Duplicate POS bootstrap evidence source kind.');
      }
    }
  }

  final List<POSOutboxBootstrapEvidenceSource> sources;

  /// Inspects configured sources and returns a non-atomic evidence inventory.
  ///
  /// Missing categories remain missing; thrown source errors become unknown
  /// observations for that source. The existing classifier therefore returns
  /// unknown unless positive evidence establishes an existing store.
  Future<POSOutboxBootstrapEvidenceInventory> collect(
    POSOutboxBootstrapScope trustedScope,
  ) async {
    final observations = <POSOutboxBootstrapEvidenceObservation>[];
    for (final source in sources) {
      var status = POSOutboxBootstrapEvidenceStatus.unknown;
      try {
        status = await source.inspect(trustedScope);
      } on Object {
        status = POSOutboxBootstrapEvidenceStatus.unknown;
      }
      observations.add(
        POSOutboxBootstrapEvidenceObservation(
          kind: source.kind,
          status: status,
        ),
      );
    }
    return POSOutboxBootstrapEvidenceInventory(
      observations: observations,
      inspectionWasAtomic: false,
    );
  }
}