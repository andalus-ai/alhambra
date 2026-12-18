import 'package:alhambra_network/alhambra_network.dart';
import 'package:test/test.dart';

void main() {
  group('SseFrameParser', () {
    test('parses data, event type and id', () {
      final parser = SseFrameParser();
      parser.addLine('id: 42');
      parser.addLine('event: kitchen');
      parser.addLine('data: changed');
      expect(parser.addLine(''),
          const SseEvent(id: '42', event: 'kitchen', data: 'changed'));
    });
    test('joins multiline data and removes one optional leading space', () {
      final parser = SseFrameParser();
      parser.addLine('data: first');
      parser.addLine('data:second');
      expect(parser.addLine(''), const SseEvent(data: 'first\nsecond'));
    });
    test('ignores comments and unknown fields', () {
      final parser = SseFrameParser();
      expect(parser.addLine(': heartbeat'), isNull);
      expect(parser.addLine('unknown: value'), isNull);
      parser.addLine('data: ok');
      expect(parser.addLine(''), const SseEvent(data: 'ok'));
    });
    test('persists last event id and resets event type', () {
      final parser = SseFrameParser();
      parser.addLine('id: cursor-1');
      parser.addLine('event: update');
      parser.addLine('data: one');
      expect(parser.addLine(''),
          const SseEvent(id: 'cursor-1', event: 'update', data: 'one'));
      parser.addLine('data: two');
      expect(parser.addLine(''), const SseEvent(id: 'cursor-1', data: 'two'));
    });
    test('ignores NUL ids and dispatches pending frame on close', () {
      final parser = SseFrameParser();
      parser.addLine('id: valid');
      parser.addLine('id: invalid${String.fromCharCode(0)}id');
      parser.addLine('data: final');
      expect(parser.close(), const SseEvent(id: 'valid', data: 'final'));
      expect(parser.close(), isNull);
    });
    test('does not dispatch an event without data', () {
      final parser = SseFrameParser();
      parser.addLine('id: cursor');
      expect(parser.addLine(''), isNull);
      expect(parser.close(), isNull);
    });
  });
}
