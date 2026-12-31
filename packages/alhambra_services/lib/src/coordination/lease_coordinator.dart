import 'dart:async';

import 'lease_fence.dart';

/// Raised when another owner holds a scope beyond the configured wait bound.
final class LeaseUnavailableException implements Exception {
  const LeaseUnavailableException(this.scopeKey);
  final String scopeKey;

  @override
  String toString() => 'LeaseUnavailableException($scopeKey)';
}

/// Raised when a lease expires, is replaced, or cannot be safely renewed.
/// The action may have performed effects before loss was detected; callers
/// must reconcile authoritative state instead of blindly replaying it.
final class LeaseLostException implements Exception {
  const LeaseLostException(this.scopeKey, this.fencingToken);
  final String scopeKey;
  final int fencingToken;

  @override
  String toString() => 'LeaseLostException($scopeKey, $fencingToken)';
}

/// Executes one operation under a backend-owned, renewable scope lease.
///
/// This class provides bounded acquisition and lease renewal. It does not make
/// writes safe by itself: every persistence adapter used by [action] must
/// enforce the supplied [LeaseFence.fencingToken] atomically with its write.
/// The backend store owns clock, lease expiry, owner comparison and the
/// monotonic fencing sequence.
final class LeaseCoordinator {
  LeaseCoordinator({
    required LeaseStorePort store,
    required this.ownerId,
    this.leaseDuration = const Duration(seconds: 30),
    this.renewalInterval = const Duration(seconds: 8),
    this.acquireTimeout = const Duration(seconds: 5),
    this.acquireRetryInterval = const Duration(milliseconds: 100),
  }) : _store = store {
    if (ownerId.trim().isEmpty || ownerId != ownerId.trim()) {
      throw ArgumentError.value(ownerId, 'ownerId');
    }
    if (leaseDuration <= Duration.zero ||
        renewalInterval <= Duration.zero ||
        renewalInterval >= leaseDuration ||
        acquireTimeout < Duration.zero ||
        acquireRetryInterval <= Duration.zero) {
      throw ArgumentError('Invalid lease duration, renewal interval or acquisition bounds.');
    }
  }

  final LeaseStorePort _store;
  final String ownerId;
  final Duration leaseDuration;
  final Duration renewalInterval;
  final Duration acquireTimeout;
  final Duration acquireRetryInterval;

  Future<T> runExclusive<T>({
    required String scopeKey,
    required Future<T> Function(LeaseFence fence) action,
  }) async {
    _validateScope(scopeKey);
    final grant = await _acquire(scopeKey);
    final fence = grant.fence;
    var stopping = false;
    var leaseLost = false;

    final heartbeat = () async {
      while (!stopping) {
        await Future<void>.delayed(renewalInterval);
        if (stopping) return;
        try {
          final renewed = await _store.renew(
            fence: fence,
            leaseDuration: leaseDuration,
          );
          if (renewed == null || !_sameFence(renewed.fence, fence)) {
            leaseLost = true;
            return;
          }
        } catch (_) {
          // Fail closed. A transient renewal error is indistinguishable from
          // lease loss; the protected action's writes remain fence-checked.
          leaseLost = true;
          return;
        }
      }
    }();

    Object? actionError;
    StackTrace? actionStack;
    T? value;
    var actionCompleted = false;
    try {
      value = await action(fence);
      actionCompleted = true;
    } catch (error, stack) {
      actionError = error;
      actionStack = stack;
    } finally {
      stopping = true;
      await heartbeat;
    }

    var released = false;
    try {
      released = await _store.release(fence: fence);
    } catch (_) {
      // Release failure means the lease may remain until backend expiry.
    }

    if (actionError != null) {
      Error.throwWithStackTrace(actionError, actionStack!);
    }
    if (leaseLost || !released || !actionCompleted) {
      throw LeaseLostException(scopeKey, fence.fencingToken);
    }
    return value as T;
  }

  Future<LeaseGrant> _acquire(String scopeKey) async {
    final stopwatch = Stopwatch()..start();
    var firstAttempt = true;
    while (true) {
      if (!firstAttempt && stopwatch.elapsed >= acquireTimeout) {
        throw LeaseUnavailableException(scopeKey);
      }
      firstAttempt = false;
      final grant = await _store.tryAcquire(
        scopeKey: scopeKey,
        ownerId: ownerId,
        leaseDuration: leaseDuration,
      );
      if (grant != null) {
        if (!grant.fence.isValid ||
            grant.fence.scopeKey != scopeKey ||
            grant.fence.ownerId != ownerId) {
          throw StateError('Lease store returned an invalid ownership fence.');
        }
        return grant;
      }
      if (stopwatch.elapsed >= acquireTimeout) {
        throw LeaseUnavailableException(scopeKey);
      }
      final remaining = acquireTimeout - stopwatch.elapsed;
      await Future<void>.delayed(
        remaining < acquireRetryInterval ? remaining : acquireRetryInterval,
      );
    }
  }

  static bool _sameFence(LeaseFence left, LeaseFence right) =>
      left.scopeKey == right.scopeKey &&
      left.ownerId == right.ownerId &&
      left.leaseId == right.leaseId &&
      left.fencingToken == right.fencingToken;

  static void _validateScope(String scopeKey) {
    if (scopeKey.trim().isEmpty || scopeKey != scopeKey.trim()) {
      throw ArgumentError.value(scopeKey, 'scopeKey');
    }
  }
}
