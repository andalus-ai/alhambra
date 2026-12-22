import 'dart:convert';

/// The first supported Alhambra realtime protocol version.
const int realtimeProtocolVersion = 1;

/// A validated, transport-independent realtime message envelope.
///
/// [payload] is capability-owned data. The envelope deliberately contains no
/// principal or tenant authority; trusted scope is established by the host.
final class RealtimeMessage {
  RealtimeMessage({
    required this.messageId,
    required this.kind,
    required this.sentAt,
    required this.payload,
    this.protocolVersion = realtimeProtocolVersion,
    this.correlationId,
    this.causationId,
    this.schemaId,
    this.schemaVersion,
    this.sequence,
    Map<String, Object?> extensions = const {},
  }) : extensions = Map.unmodifiable(extensions) {
    if (protocolVersion < 1) {
      throw ArgumentError.value(protocolVersion, 'protocolVersion');
    }
    if (messageId.trim().isEmpty) {
      throw ArgumentError.value(messageId, 'messageId');
    }
    if (kind.trim().isEmpty) {
      throw ArgumentError.value(kind, 'kind');
    }
    if (schemaVersion != null && schemaVersion! < 1) {
      throw ArgumentError.value(schemaVersion, 'schemaVersion');
    }
    if (extensions.keys.any((key) => key.trim().isEmpty)) {
      throw ArgumentError('Extension keys must not be empty.');
    }
  }

  final int protocolVersion;
  final String messageId;
  final String kind;
  final DateTime sentAt;
  final Map<String, Object?>? payload;
  final String? correlationId;
  final String? causationId;
  final String? schemaId;
  final int? schemaVersion;

  /// Opaque server-issued ordering or resume metadata.
  final Object? sequence;

  /// Non-critical, namespaced metadata. Never use this for authorization.
  final Map<String, Object?> extensions;

  Map<String, Object?> toJson() => {
        'protocol_version': protocolVersion,
        'message_id': messageId,
        'kind': kind,
        'sent_at': sentAt.toUtc().toIso8601String(),
        if (correlationId != null) 'correlation_id': correlationId,
        if (causationId != null) 'causation_id': causationId,
        if (schemaId != null) 'schema_id': schemaId,
        if (schemaVersion != null) 'schema_version': schemaVersion,
        if (sequence != null) 'sequence': sequence,
        if (extensions.isNotEmpty) 'extensions': extensions,
        'payload': payload,
      };
}

/// Stable error codes for protocol parsing and dispatch boundaries.
abstract final class RealtimeProtocolErrorCode {
  static const malformedEnvelope = 'realtime.malformed_envelope';
  static const unsupportedVersion = 'realtime.unsupported_version';
  static const unsupportedMessageKind = 'realtime.unsupported_message_kind';
  static const handlerFailed = 'realtime.handler_failed';
}

/// A safe, typed protocol failure. Do not put secrets or raw payloads in
/// [message].
final class RealtimeProtocolException implements Exception {
  const RealtimeProtocolException({
    required this.code,
    required this.message,
  });

  final String code;
  final String message;

  @override
  String toString() => 'RealtimeProtocolException($code): $message';
}

/// Codec contract shared by all realtime transports.
abstract interface class RealtimeMessageCodec {
  String encode(RealtimeMessage message);
  RealtimeMessage decode(String encoded);
}

/// JSON baseline codec for protocol version 1.
final class JsonRealtimeMessageCodec implements RealtimeMessageCodec {
  const JsonRealtimeMessageCodec();

  @override
  String encode(RealtimeMessage message) => jsonEncode(message.toJson());

  @override
  RealtimeMessage decode(String encoded) {
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! Map) {
        throw const FormatException('Envelope must be a JSON object.');
      }
      final json = Map<String, Object?>.from(decoded);
      final version = json['protocol_version'];
      final messageId = json['message_id'];
      final kind = json['kind'];
      final sentAt = json['sent_at'];
      final payload = json['payload'];
      final schemaVersion = json['schema_version'];
      final extensions = json['extensions'];

      if (version is! int ||
          messageId is! String ||
          kind is! String ||
          sentAt is! String ||
          (payload != null && payload is! Map) ||
          (schemaVersion != null && schemaVersion is! int) ||
          (extensions != null && extensions is! Map)) {
        throw const FormatException('Envelope fields have invalid types.');
      }
      if (version != realtimeProtocolVersion) {
        throw RealtimeProtocolException(
          code: RealtimeProtocolErrorCode.unsupportedVersion,
          message: 'Protocol version $version is not supported.',
        );
      }

      final parsedTime = DateTime.tryParse(sentAt);
      if (parsedTime == null) {
        throw const FormatException('sent_at must be an RFC 3339 timestamp.');
      }

      return RealtimeMessage(
        protocolVersion: version,
        messageId: messageId,
        kind: kind,
        sentAt: parsedTime.toUtc(),
        payload: payload == null
            ? null
            : Map<String, Object?>.from(payload as Map),
        correlationId: _optionalString(json, 'correlation_id'),
        causationId: _optionalString(json, 'causation_id'),
        schemaId: _optionalString(json, 'schema_id'),
        schemaVersion: schemaVersion as int?,
        sequence: json['sequence'],
        extensions: extensions == null
            ? const {}
            : Map<String, Object?>.from(extensions as Map),
      );
    } on RealtimeProtocolException {
      rethrow;
    } on Object {
      throw const RealtimeProtocolException(
        code: RealtimeProtocolErrorCode.malformedEnvelope,
        message: 'Realtime message envelope is malformed.',
      );
    }
  }

  String? _optionalString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value == null) return null;
    if (value is String) return value;
    throw const RealtimeProtocolException(
      code: RealtimeProtocolErrorCode.malformedEnvelope,
      message: 'Optional envelope field has an invalid type.',
    );
  }
}
