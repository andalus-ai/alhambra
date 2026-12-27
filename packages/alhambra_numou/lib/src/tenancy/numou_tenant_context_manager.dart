import '../auth/numou_token_set.dart';
import 'numou_tenant_context.dart';
import 'numou_tenant_context_store.dart';

/// Coordinates tenant switching without introducing a second auth/session
/// authority. The host begins a switch before requesting tenant exchange and
/// activates only the latest successful exchange result.
final class NumouTenantContextManager {
  NumouTenantContextManager({
    required NumouTenantContextStore store,
    Future<void> Function(String tenantId)? onTenantInvalidated,
  })  : _store = store,
        _onTenantInvalidated = onTenantInvalidated;

  final NumouTenantContextStore _store;
  final Future<void> Function(String tenantId)? _onTenantInvalidated;
  Future<void> _writeTail = Future<void>.value();
  int _switchRevision = 0;

  /// Starts a tenant switch, invalidates the previous local context and
  /// credentials, and returns a revision ticket for the exchange operation.
  Future<int> beginSwitch() {
    final revision = ++_switchRevision;
    final operation = _writeTail
        .catchError((Object _) {})
        .then((_) => _clearActiveTenant());
    _writeTail = operation;
    return operation.then((_) => revision);
  }

  /// Returns a lease for the currently active tenant, or null when there is
  /// no valid tenant-bound access credential.
  ///
  /// The revision is sampled before reading storage and checked again after
  /// the asynchronous reads so a concurrent switch cannot produce a mixed
  /// tenant/credential snapshot.
  Future<NumouTenantRequestLease?> captureRequestLease() async {
    final pendingWrites = _writeTail;
    await pendingWrites.catchError((Object _) {});
    if (!identical(pendingWrites, _writeTail)) return null;
    final revision = _switchRevision;
    final context = await _store.readContext();
    if (context == null) return null;
    final tokens = await _store.read();
    if (!identical(pendingWrites, _writeTail) ||
        revision != _switchRevision ||
        tokens == null ||
        tokens.accessToken.trim().isEmpty ||
        !DateTime.now().isBefore(tokens.expiresAt)) {
      return null;
    }
    return NumouTenantRequestLease._(
      tenantId: context.tenantId,
      revision: revision,
    );
  }

  /// Checks that [lease] still identifies the active tenant generation and
  /// that its local tenant-bound access credential remains valid.
  ///
  /// This is a lifecycle check, not an authorization decision.
  Future<bool> isRequestLeaseCurrent(NumouTenantRequestLease lease) async {
    final pendingWrites = _writeTail;
    await pendingWrites.catchError((Object _) {});
    if (!identical(pendingWrites, _writeTail) ||
        lease.revision != _switchRevision) {
      return false;
    }
    final context = await _store.readContext();
    if (context == null || context.tenantId != lease.tenantId) return false;
    final tokens = await _store.read();
    return identical(pendingWrites, _writeTail) &&
        lease.revision == _switchRevision &&
        tokens != null &&
        tokens.accessToken.trim().isNotEmpty &&
        DateTime.now().isBefore(tokens.expiresAt);
  }

  /// Current metadata is returned only while its corresponding access
  /// credential is present and unexpired. This is a local convenience
  /// snapshot, not an authorization decision.
  Future<NumouTenantContext?> currentContext() async {
    await _writeTail.catchError((Object _) {});
    final context = await _store.readContext();
    if (context == null) return null;

    final tokens = await _store.read();
    if (tokens == null ||
        tokens.accessToken.trim().isEmpty ||
        !DateTime.now().isBefore(tokens.expiresAt)) {
      return null;
    }
    return context;
  }

  /// Activates a tenant using credentials returned by Numou's successful
  /// tenant-exchange response. Returns false when [switchRevision] is stale.
  ///
  /// The store must persist context and credentials atomically. The versioned
  /// token-store contract also prevents an older in-flight refresh from
  /// overwriting credentials after this switch.
  Future<bool> activate({
    required int switchRevision,
    required NumouTenantContext context,
    required NumouTokenSet tenantBoundTokens,
  }) {
    if (tenantBoundTokens.accessToken.trim().isEmpty) {
      throw ArgumentError.value(
        tenantBoundTokens.accessToken,
        'tenantBoundTokens',
        'Access token must not be empty.',
      );
    }
    if (!DateTime.now().isBefore(tenantBoundTokens.expiresAt)) {
      throw ArgumentError.value(
        tenantBoundTokens.expiresAt,
        'tenantBoundTokens',
        'Tenant-bound access token must not be expired.',
      );
    }

    final operation = _writeTail.catchError((Object _) {}).then((_) async {
      if (switchRevision != _switchRevision) return false;
      await _store.activate(context: context, tokens: tenantBoundTokens);
      return true;
    });
    _writeTail = operation.then<void>((_) {});
    return operation;
  }

  /// Clears tenant context and credentials and invalidates all outstanding
  /// exchange tickets and request leases.
  Future<void> clear() {
    ++_switchRevision;
    final operation = _writeTail
        .catchError((Object _) {})
        .then((_) => _clearActiveTenant());
    _writeTail = operation;
    return operation;
  }

  /// Clears credentials/context and then invalidates only the previous
  /// tenant's local cache namespace. Cleanup attempts both operations and
  /// surfaces the first failure after both have been attempted.
  Future<void> _clearActiveTenant() async {
    NumouTenantContext? previousContext;
    Object? failure;
    StackTrace? failureStack;

    void capture(Object error, StackTrace stackTrace) {
      failure ??= error;
      failureStack ??= stackTrace;
    }

    try {
      previousContext = await _store.readContext();
    } catch (error, stackTrace) {
      capture(error, stackTrace);
    }

    try {
      await _store.clear();
    } catch (error, stackTrace) {
      capture(error, stackTrace);
    }

    if (previousContext != null && _onTenantInvalidated != null) {
      try {
        await _onTenantInvalidated(previousContext!.tenantId);
      } catch (error, stackTrace) {
        capture(error, stackTrace);
      }
    }

    if (failure != null) {
      Error.throwWithStackTrace(failure!, failureStack!);
    }
  }
}

/// Opaque local identity for a tenant generation; never an authorization token.
final class NumouTenantRequestLease {
  const NumouTenantRequestLease._({
    required this.tenantId,
    required this.revision,
  });

  final String tenantId;
  final int revision;
}
