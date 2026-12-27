import 'dart:async';
import 'dart:convert';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

void main() {
  group('RealtimeSendQueue', () {
    test('serializes writes and preserves FIFO order', () async {
      final writes = <String>[];
      final firstWrite = Completer<void>();
      final queue = RealtimeSendQueue(
        maxPendingMessages: 3,
        sender: (frame) async {
          writes.add(frame);
          if (frame == 'one') await firstWrite.future;
        },
      );

      final one = queue.enqueue('one');
      final two = queue.enqueue('two');
      final three = queue.enqueue('three');
      expect(queue.pendingMessages, 3);
      expect(writes, ['one']);

      firstWrite.complete();
      await Future.wait([one, two, three]);

      expect(writes, ['one', 'two', 'three']);
      expect(queue.pendingMessages, 0);
      expect(queue.pendingBytes, 0);
      queue.close();
    });

    test('rejects message-count and UTF-8 byte-budget overflow', () async {
      final gate = Completer<void>();
      final queue = RealtimeSendQueue(
        maxPendingMessages: 1,
        maxPendingBytes: 4,
        sender: (_) => gate.future,
      );

      final accepted = queue.enqueue('éé');
      await expectLater(
        queue.enqueue('x'),
        throwsA(isA<RealtimeQueueFullException>()),
      );
      await expectLater(
        queue.enqueue('12345'),
        throwsA(isA<RealtimeQueueFullException>()),
      );

      gate.complete();
      await accepted;
      expect(queue.pendingBytes, 0);
      queue.close();
    });

    test('rejects aggregate pending-byte overflow', () async {
      final gate = Completer<void>();
      final queue = RealtimeSendQueue(
        maxPendingMessages: 3,
        maxPendingBytes: 4,
        sender: (_) => gate.future,
      );

      final accepted = queue.enqueue('abc');
      await expectLater(
        queue.enqueue('de'),
        throwsA(isA<RealtimeQueueFullException>()),
      );
      expect(queue.pendingMessages, 1);
      expect(queue.pendingBytes, 3);

      gate.complete();
      await accepted;
      expect(queue.pendingBytes, 0);
      queue.close();
    });

    test('discard rejects waiting frames but lets in-flight write settle',
        () async {
      final gate = Completer<void>();
      final writes = <String>[];
      final queue = RealtimeSendQueue(
        sender: (frame) async {
          writes.add(frame);
          if (frame == 'active') await gate.future;
        },
      );

      final active = queue.enqueue('active');
      final waiting = queue.enqueue('waiting');
      await Future<void>.delayed(Duration.zero);
      final waitingRejected = expectLater(waiting, throwsStateError);
      queue.discardPending();

      await waitingRejected;
      expect(writes, ['active']);
      gate.complete();
      await active;
      expect(queue.pendingMessages, 0);
      queue.close();
    });

    test('failed write rejects later queued frames and queue can be reused',
        () async {
      var shouldFail = true;
      final writes = <String>[];
      final queue = RealtimeSendQueue(
        sender: (frame) async {
          writes.add(frame);
          if (frame == 'bad' && shouldFail) {
            throw StateError('write failed');
          }
        },
      );

      final bad = queue.enqueue('bad');
      final skipped = queue.enqueue('skipped');
      final badRejected = expectLater(bad, throwsStateError);
      final skippedRejected = expectLater(skipped, throwsStateError);
      await Future.wait([badRejected, skippedRejected]);
      expect(writes, ['bad']);
      expect(queue.pendingMessages, 0);

      shouldFail = false;
      await queue.enqueue('recovered');
      expect(writes, ['bad', 'recovered']);
      queue.close();
    });

    test('counts UTF-8 bytes rather than Dart code units', () async {
      final gate = Completer<void>();
      final queue = RealtimeSendQueue(
        maxPendingBytes: 3,
        sender: (_) => gate.future,
      );
      final accepted = queue.enqueue('€');
      expect(queue.pendingBytes, utf8.encode('€').length);
      gate.complete();
      await accepted;
      queue.close();
    });

    test('rejects new frames after permanent close', () async {
      final queue = RealtimeSendQueue(sender: (_) async {});
      queue.close();
      await expectLater(queue.enqueue('x'), throwsStateError);
    });
  });
}
