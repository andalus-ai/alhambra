import 'dart:async';
import 'dart:convert';

import 'package:alhambra_network/alhambra_network.dart';
import 'package:dio/dio.dart';

/// Dio-backed implementation of the shared SSE stream contract.
///
/// The caller owns [dio] when injecting it. This adapter does not close a
/// shared Dio instance, refresh credentials, or reconnect automatically.
final class DioSseClient implements SseClient {
  DioSseClient({Dio? dio}) : _dio = dio ?? Dio();

  final Dio _dio;

  @override
  Stream<SseEvent> connect(String url, {Map<String, String>? headers}) async* {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        (uri.scheme != 'https' && uri.scheme != 'http') ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      throw ArgumentError.value(
          url, 'url', 'Expected an HTTP(S) URL without embedded credentials.');
    }

    final cancelToken = CancelToken();
    try {
      final requestHeaders = <String, String>{
        ...?headers,
        Headers.acceptHeader: 'text/event-stream',
        'Cache-Control': 'no-cache',
      };
      final response = await _dio.get<ResponseBody>(
        uri.toString(),
        cancelToken: cancelToken,
        options: Options(
          responseType: ResponseType.stream,
          headers: requestHeaders,
          validateStatus: (_) => true,
        ),
      );

      final status = response.statusCode ?? 0;
      if (status != 200) {
        throw SseTransportException('Unexpected SSE HTTP status.',
            statusCode: status);
      }
      final contentType = response.headers.value(Headers.contentTypeHeader);
      final mediaType = contentType?.split(';').first.trim().toLowerCase();
      if (mediaType != 'text/event-stream') {
        throw SseTransportException('Expected text/event-stream content type.',
            statusCode: status);
      }
      final body = response.data;
      if (body == null) {
        throw SseTransportException('SSE response body was empty.',
            statusCode: status);
      }

      final parser = SseFrameParser();
      var firstLine = true;
      await for (var line in body.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter())) {
        if (firstLine) {
          firstLine = false;
          if (line.startsWith('\uFEFF')) line = line.substring(1);
        }
        final event = parser.addLine(line);
        if (event != null) yield event;
      }
      final finalEvent = parser.close();
      if (finalEvent != null) yield finalEvent;
    } on DioException catch (error) {
      if (cancelToken.isCancelled) return;
      throw SseTransportException(
        'SSE connection failed: ${error.type.name}',
        statusCode: error.response?.statusCode,
      );
    } finally {
      if (!cancelToken.isCancelled) {
        cancelToken.cancel('SSE subscription ended.');
      }
    }
  }
}

/// A sanitized transport failure that does not expose request headers/tokens.
final class SseTransportException implements Exception {
  const SseTransportException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => statusCode == null
      ? 'SseTransportException: $message'
      : 'SseTransportException: $message (HTTP $statusCode)';
}
