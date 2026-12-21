import 'dart:convert';

import 'package:alhambra_network_dio/alhambra_network_dio.dart';
import 'package:dio/dio.dart';
import 'package:test/test.dart';

void main() {
  group('DioSseClient', () {
    test('sends SSE headers and parses a streamed response', () async {
      final adapter = _SseAdapter(
        statusCode: 200,
        contentType: 'text/event-stream; charset=utf-8',
        body: 'id: 8\nevent: ticket\ndata: first\ndata: second\n\n',
      );
      final dio = Dio()..httpClientAdapter = adapter;
      final client = DioSseClient(dio: dio);
      final events = await client.connect(
        'https://api.example.test/events',
        headers: const {'Authorization': 'Bearer test-token'},
      ).toList();

      expect(adapter.lastOptions?.headers['Accept'], 'text/event-stream');
      expect(
          adapter.lastOptions?.headers['Authorization'], 'Bearer test-token');
      expect(events, hasLength(1));
      expect(events.single.id, '8');
      expect(events.single.event, 'ticket');
      expect(events.single.data, 'first\nsecond');
      dio.close(force: true);
    });

    test('rejects non-200 HTTP responses', () async {
      final dio = Dio()
        ..httpClientAdapter = _SseAdapter(
          statusCode: 401,
          contentType: 'application/json',
          body: '{}',
        );
      expect(
        () => DioSseClient(dio: dio)
            .connect('https://api.example.test/events')
            .toList(),
        throwsA(isA<SseTransportException>()
            .having((e) => e.statusCode, 'statusCode', 401)),
      );
      dio.close(force: true);
    });

    test('rejects an unexpected content type', () async {
      final dio = Dio()
        ..httpClientAdapter = _SseAdapter(
          statusCode: 200,
          contentType: 'application/json',
          body: '{}',
        );
      expect(
        () => DioSseClient(dio: dio).connect('https://api.example.test/events').toList(),
        throwsA(isA<SseTransportException>()),
      );
      dio.close(force: true);
    });

    test('rejects credential-bearing and non-http URLs', () async {
      final client = DioSseClient();
      await expectLater(
        client.connect('ftp://api.example.test/events'),
        emitsError(isA<ArgumentError>()),
      );
      await expectLater(
        client.connect('https://user:pass@api.example.test/events'),
        emitsError(isA<ArgumentError>()),
      );
    });

    test('flushes a final event when the response ends without a blank line',
        () async {
      final dio = Dio()
        ..httpClientAdapter = _SseAdapter(
          statusCode: 200,
          contentType: 'text/event-stream',
          body: 'data: final',
        );
      final events = await DioSseClient(dio: dio)
          .connect('https://api.example.test/events')
          .toList();
      expect(events, hasLength(1));
      expect(events.single.data, 'final');
      dio.close(force: true);
    });
  });
}

final class _SseAdapter implements HttpClientAdapter {
  _SseAdapter(
      {required this.statusCode,
      required this.contentType,
      required this.body});

  final int statusCode;
  final String contentType;
  final String body;
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return ResponseBody.fromString(
      body,
      statusCode,
      headers: {
        Headers.contentTypeHeader: [contentType]
      },
    );
  }

  @override
  void close({bool force = false}) {}
}