import 'dart:async';
import 'dart:collection';
import 'dart:convert';

/// Raised when an outbound frame cannot be accepted without exceeding limits.
final class RealtimeQueueFullException implements Exception {
  const RealtimeQueueFullException(this.message);

  final String message;

  @override
  String toString() => 'RealtimeQueueFullException: $message';
}

/// A bounded, FIFO, single-writer queue for encoded realtime frames.
///
/// Capacity includes the in-flight frame as well as frames waiting to be sent.
/// The queue never silently drops accepted frames. [discardPending] rejects
/// frames that have not started writing; an in-flight platform write cannot
/// be cancelled by this transport-neutral abstraction.
final class RealtimeSendQueue {
  RealtimeSendQueue({
    required Future<void> Function(String frame) sender,
    this.maxPendingMessages = 256,
    this.maxPendingBytes = 4 * 1024 * 1024,
  }) : _sender = sender {
    if (maxPendingMessages < 1) {
      throw ArgumentError.value(maxPendingMessages, 'maxPendingMessages');
    }
    if (maxPendingBytes < 1) {
      throw ArgumentError.value(maxPendingBytes, 'maxPendingBytes');
    }
  }

  final Future<void> Function(String frame) _sender;
  final int maxPendingMessages;
  final int maxPendingBytes;
  final ListQueue<_PendingFrame> _queue = ListQueue<_PendingFrame>();

  int _pendingMessages = 0;
  int _pendingBytes = 0;
  bool _writing = false;
  bool _closed = false;

  int get pendingMessages => _pendingMessages;
  int get pendingBytes => _pendingBytes;
  bool get isClosed => _closed;

  /// Accepts a frame if both count and UTF-8 byte budgets permit it.
  ///
  /// The returned future completes only when the underlying sender completes.
  Future<void> enqueue(String frame) {
    if (_closed) {
      return Future<void>.error(StateError('Realtime send queue is closed.'));
    }
    final bytes = utf8.encode(frame).length;
    if (bytes > maxPendingBytes) {
      return Future<void>.error(const RealtimeQueueFullException(
        'Frame exceeds the maximum outbound byte budget.',
      ));
    }
    if (_pendingMessages >= maxPendingMessages ||
        _pendingBytes + bytes > maxPendingBytes) {
      return Future<void>.error(const RealtimeQueueFullException(
        'Outbound queue capacity has been reached.',
      ));
    }

    final pending = _PendingFrame(frame, bytes);
    _queue.addLast(pending);
    _pendingMessages++;
    _pendingBytes += bytes;
    _drain();
    return pending.completer.future;
  }

  /// Rejects waiting frames but keeps the queue reusable for a later session.
  ///
  /// A write already handed to the platform sender is allowed to settle.
  void discardPending() {
    while (_queue.isNotEmpty) {
      final pending = _queue.removeFirst();
      _pendingMessages--;
      _pendingBytes -= pending.bytes;
      if (!pending.completer.isCompleted) {
        pending.completer.completeError(
          StateError('Realtime frame discarded before write started.'),
        );
      }
    }
  }

  /// Permanently rejects new frames and discards frames not yet being written.
  void close() {
    if (_closed) return;
    _closed = true;
    discardPending();
  }

  void _drain() {
    if (_writing || _closed) return;
    _writing = true;
    unawaited(_writeLoop());
  }

  Future<void> _writeLoop() async {
    try {
      while (!_closed && _queue.isNotEmpty) {
        final pending = _queue.removeFirst();
        try {
          await _sender(pending.frame);
          if (!pending.completer.isCompleted) {
            pending.completer.complete();
          }
        } catch (error, stackTrace) {
          if (!pending.completer.isCompleted) {
            pending.completer.completeError(error, stackTrace);
          }
          // A failed frame invalidates the ordering of later queued frames.
          // Reject them instead of silently continuing on an uncertain stream.
          discardPending();
          break;
        } finally {
          _pendingMessages--;
          _pendingBytes -= pending.bytes;
        }
      }
    } finally {
      _writing = false;
      if (!_closed && _queue.isNotEmpty) _drain();
    }
  }
}

final class _PendingFrame {
  _PendingFrame(this.frame, this.bytes);

  final String frame;
  final int bytes;
  final Completer<void> completer = Completer<void>();
}
