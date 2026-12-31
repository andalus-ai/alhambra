/// Versioned server/client contract for acknowledged realtime subscriptions.
///
/// This package defines wire values and validation only. A backend must
/// implement authorization, durable sequencing, retention, replay and live
/// handoff before advertising recovery support.
abstract final class RealtimeSubscriptionProtocol {
  static const schemaId = 'alhambra.realtime.subscription';
  static const schemaVersion = 1;

  static const subscribe = 'realtime.subscription.subscribe';
  static const unsubscribe = 'realtime.subscription.unsubscribe';
  static const acknowledgement = 'realtime.subscription.ack';
  static const event = 'realtime.subscription.event';
  static const replayComplete = 'realtime.subscription.replay_complete';
  static const recoveryRequired = 'realtime.subscription.recovery_required';
}

/// Opaque position supplied by a consumer when requesting server replay.
///
/// The sequence is scoped to one subscription. The cursor is opaque and is
/// never an authorization credential.
final class RealtimeSubscriptionResumePosition {
  RealtimeSubscriptionResumePosition({
    required this.afterSequence,
    this.cursor,
  }) {
    if (afterSequence < 0) {
      throw ArgumentError.value(afterSequence, 'afterSequence');
    }
    if (cursor != null && cursor!.isEmpty) {
      throw ArgumentError.value(cursor, 'cursor');
    }
  }

  final int afterSequence;
  final String? cursor;

  Map<String, Object?> toJson() => {
        'after_sequence': afterSequence,
        if (cursor != null) 'cursor': cursor,
      };

  static RealtimeSubscriptionResumePosition fromJson(
    Map<String, Object?> json,
  ) {
    final sequence = json['after_sequence'];
    final cursor = json['cursor'];
    if (sequence is! int ||
        sequence < 0 ||
        (cursor != null && (cursor is! String || cursor.isEmpty))) {
      throw const FormatException('Invalid subscription resume position.');
    }
    return RealtimeSubscriptionResumePosition(
      afterSequence: sequence,
      cursor: cursor as String?,
    );
  }
}

enum RealtimeSubscriptionRecoveryStatus {
  notRequested('not_requested'),
  live('live'),
  replaying('replaying'),
  caughtUp('caught_up'),
  cursorExpired('cursor_expired'),
  cursorInvalid('cursor_invalid'),
  unsupported('unsupported'),
  retentionGap('retention_gap');

  const RealtimeSubscriptionRecoveryStatus(this.wireValue);

  final String wireValue;

  static RealtimeSubscriptionRecoveryStatus parse(Object? value) {
    for (final status in values) {
      if (status.wireValue == value) return status;
    }
    throw const FormatException('Unknown subscription recovery status.');
  }
}

/// Recovery state returned in a subscribe acknowledgement or recovery message.
///
/// [replayThroughSequence] is the fixed high-water mark for the replay phase.
/// Events after that mark are buffered by the server and delivered after the
/// replay-complete barrier, in sequence order.
final class RealtimeSubscriptionRecoveryMetadata {
  RealtimeSubscriptionRecoveryMetadata({
    required this.status,
    this.requestedAfterSequence,
    this.earliestAvailableSequence,
    this.replayThroughSequence,
    this.streamHeadSequence,
    this.errorCode,
  }) {
    if (requestedAfterSequence != null && requestedAfterSequence! < 0) {
      throw ArgumentError.value(requestedAfterSequence, 'requestedAfterSequence');
    }
    if (earliestAvailableSequence != null && earliestAvailableSequence! < 1) {
      throw ArgumentError.value(
        earliestAvailableSequence,
        'earliestAvailableSequence',
      );
    }
    if (replayThroughSequence != null && replayThroughSequence! < 0) {
      throw ArgumentError.value(replayThroughSequence, 'replayThroughSequence');
    }
    if (streamHeadSequence != null && streamHeadSequence! < 0) {
      throw ArgumentError.value(streamHeadSequence, 'streamHeadSequence');
    }
    if (replayThroughSequence != null &&
        streamHeadSequence != null &&
        replayThroughSequence! > streamHeadSequence!) {
      throw ArgumentError(
        'Replay high-water mark cannot exceed the observed stream head.',
      );
    }
    if (errorCode != null && errorCode!.isEmpty) {
      throw ArgumentError.value(errorCode, 'errorCode');
    }
    if ((status == RealtimeSubscriptionRecoveryStatus.replaying ||
            status == RealtimeSubscriptionRecoveryStatus.caughtUp) &&
        (replayThroughSequence == null || streamHeadSequence == null)) {
      throw ArgumentError(
        'Replay states require both replay and stream high-water marks.',
      );
    }
    if (status == RealtimeSubscriptionRecoveryStatus.replaying &&
        requestedAfterSequence != null &&
        replayThroughSequence! < requestedAfterSequence!) {
      throw ArgumentError(
        'Replay high-water mark cannot precede the requested position.',
      );
    }
    if (status == RealtimeSubscriptionRecoveryStatus.caughtUp &&
        replayThroughSequence != streamHeadSequence) {
      throw ArgumentError(
        'Caught-up recovery must have matching replay and stream heads.',
      );
    }
    if ((status == RealtimeSubscriptionRecoveryStatus.cursorExpired ||
            status == RealtimeSubscriptionRecoveryStatus.cursorInvalid ||
            status == RealtimeSubscriptionRecoveryStatus.unsupported ||
            status == RealtimeSubscriptionRecoveryStatus.retentionGap) &&
        (errorCode == null || errorCode!.isEmpty)) {
      throw ArgumentError(
        'Unrecoverable recovery outcomes require an error code.',
      );
    }
  }

  final RealtimeSubscriptionRecoveryStatus status;
  final int? requestedAfterSequence;
  final int? earliestAvailableSequence;
  final int? replayThroughSequence;
  final int? streamHeadSequence;
  final String? errorCode;

  Map<String, Object?> toJson() => {
        'status': status.wireValue,
        if (requestedAfterSequence != null)
          'requested_after_sequence': requestedAfterSequence,
        if (earliestAvailableSequence != null)
          'earliest_available_sequence': earliestAvailableSequence,
        if (replayThroughSequence != null)
          'replay_through_sequence': replayThroughSequence,
        if (streamHeadSequence != null)
          'stream_head_sequence': streamHeadSequence,
        if (errorCode != null) 'error_code': errorCode,
      };

  static RealtimeSubscriptionRecoveryMetadata fromJson(
    Map<String, Object?> json,
  ) {
    final requested = json['requested_after_sequence'];
    final earliest = json['earliest_available_sequence'];
    final replayThrough = json['replay_through_sequence'];
    final head = json['stream_head_sequence'];
    final errorCode = json['error_code'];
    if ((requested != null && requested is! int) ||
        (earliest != null && earliest is! int) ||
        (replayThrough != null && replayThrough is! int) ||
        (head != null && head is! int) ||
        (errorCode != null && errorCode is! String)) {
      throw const FormatException('Invalid subscription recovery metadata.');
    }
    return RealtimeSubscriptionRecoveryMetadata(
      status: RealtimeSubscriptionRecoveryStatus.parse(json['status']),
      requestedAfterSequence: requested as int?,
      earliestAvailableSequence: earliest as int?,
      replayThroughSequence: replayThrough as int?,
      streamHeadSequence: head as int?,
      errorCode: errorCode as String?,
    );
  }
}

/// Server barrier indicating that all replay events through a fixed high-water
/// mark have been emitted and buffered live events may now be flushed.
final class RealtimeSubscriptionReplayComplete {
  RealtimeSubscriptionReplayComplete({
    required this.subscriptionId,
    required this.replayedThroughSequence,
    required this.streamHeadSequence,
  }) {
    if (subscriptionId.trim().isEmpty) {
      throw ArgumentError.value(subscriptionId, 'subscriptionId');
    }
    if (replayedThroughSequence < 0 || streamHeadSequence < 0) {
      throw ArgumentError('Replay sequence values must be non-negative.');
    }
    if (replayedThroughSequence != streamHeadSequence) {
      throw ArgumentError(
        'Replay completion must identify the exact captured stream head.',
      );
    }
  }

  final String subscriptionId;
  final int replayedThroughSequence;
  final int streamHeadSequence;

  Map<String, Object?> toJson() => {
        'subscription_id': subscriptionId,
        'replayed_through_sequence': replayedThroughSequence,
        'stream_head_sequence': streamHeadSequence,
      };

  static RealtimeSubscriptionReplayComplete fromJson(
    Map<String, Object?> json,
  ) {
    final id = json['subscription_id'];
    final replayed = json['replayed_through_sequence'];
    final head = json['stream_head_sequence'];
    if (id is! String || replayed is! int || head is! int) {
      throw const FormatException('Invalid subscription replay barrier.');
    }
    return RealtimeSubscriptionReplayComplete(
      subscriptionId: id,
      replayedThroughSequence: replayed,
      streamHeadSequence: head,
    );
  }
}


/// Explicit server response when the requested recovery position cannot be
/// replayed. The host must reconcile before establishing a new baseline.
final class RealtimeSubscriptionRecoveryRequired {
  RealtimeSubscriptionRecoveryRequired({
    required this.subscriptionId,
    required this.recovery,
  }) {
    if (subscriptionId.trim().isEmpty) {
      throw ArgumentError.value(subscriptionId, 'subscriptionId');
    }
    if (recovery.status != RealtimeSubscriptionRecoveryStatus.cursorExpired &&
        recovery.status != RealtimeSubscriptionRecoveryStatus.cursorInvalid &&
        recovery.status != RealtimeSubscriptionRecoveryStatus.unsupported &&
        recovery.status != RealtimeSubscriptionRecoveryStatus.retentionGap) {
      throw ArgumentError.value(
        recovery.status,
        'recovery.status',
        'A recovery-required message must describe an unrecoverable resume outcome.',
      );
    }
  }

  final String subscriptionId;
  final RealtimeSubscriptionRecoveryMetadata recovery;

  Map<String, Object?> toJson() => {
        'subscription_id': subscriptionId,
        'recovery': recovery.toJson(),
      };

  static RealtimeSubscriptionRecoveryRequired fromJson(
    Map<String, Object?> json,
  ) {
    final id = json['subscription_id'];
    final rawRecovery = json['recovery'];
    if (id is! String || rawRecovery is! Map) {
      throw const FormatException(
        'Invalid subscription recovery-required message.',
      );
    }
    return RealtimeSubscriptionRecoveryRequired(
      subscriptionId: id,
      recovery: RealtimeSubscriptionRecoveryMetadata.fromJson(
        Map<String, Object?>.from(rawRecovery),
      ),
    );
  }
}
