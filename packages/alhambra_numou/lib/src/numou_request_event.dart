import 'package:alhambra_network/alhambra_network.dart';

/// Metadata-only request event. It intentionally excludes headers, bodies,
/// tokens, query values and exception messages.
final class NumouRequestEvent {
  const NumouRequestEvent({
    required this.method,
    required this.path,
    required this.requestId,
    required this.retryCount,
    required this.duration,
    this.statusCode,
    this.failed = false,
    this.retryScheduled = false,
  });

  final RequestMethod method;
  final String path;
  final String? requestId;
  final int retryCount;
  final Duration duration;
  final int? statusCode;
  final bool failed;
  final bool retryScheduled;
}

/// Observer exceptions are isolated from request execution.
typedef NumouRequestObserver = void Function(NumouRequestEvent event);
