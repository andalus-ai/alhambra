import 'dart:convert';

import 'plugin_host_health.dart';
import 'plugin_host_lifecycle.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';

/// Stable, transport-neutral JSON representation of [PluginHostHealthSnapshot].
///
/// The codec is suitable for desktop diagnostics, server endpoints, logs, and
/// inter-process transport. It deliberately does not depend on an HTTP or
/// serialization framework.
final class PluginHostHealthSnapshotCodec {
  static const int schemaVersion = 1;

  const PluginHostHealthSnapshotCodec();

  /// Encodes a snapshot as a JSON object.
  Map<String, Object?> toJson(PluginHostHealthSnapshot snapshot) {
    return <String, Object?>{
      'schemaVersion': schemaVersion,
      'capturedAt': snapshot.capturedAt.toUtc().toIso8601String(),
      'lifecycleState': snapshot.lifecycleState.name,
      'live': snapshot.live,
      'ready': snapshot.ready,
      'status': snapshot.status.name,
      'plugins': snapshot.plugins
          .map(
            (plugin) => <String, Object?>{
              'pluginId': plugin.pluginId,
              'requirement': plugin.requirement.name,
              'state': plugin.state?.name,
              'status': plugin.status.name,
              'summary': plugin.summary,
            },
          )
          .toList(growable: false),
      'contributors': snapshot.contributors
          .map(
            (check) => <String, Object?>{
              'id': check.id,
              'status': check.status.name,
              'summary': check.summary,
            },
          )
          .toList(growable: false),
    };
  }

  /// Encodes [snapshot] to a JSON string.
  String encode(PluginHostHealthSnapshot snapshot) =>
      jsonEncode(toJson(snapshot));

  /// Decodes a JSON object created by [toJson].
  ///
  /// Unknown schema versions, missing required fields, malformed timestamps,
  /// and unknown enum values fail closed with [FormatException]. Optional
  /// fields are not silently defaulted because doing so could change readiness
  /// meaning across versions.
  PluginHostHealthSnapshot fromJson(Map<String, Object?> json) {
    final version = _requiredInt(json, 'schemaVersion');
    if (version != schemaVersion) {
      throw FormatException(
        'Unsupported plugin host health schema version: $version',
      );
    }

    final capturedAtText = _requiredString(json, 'capturedAt');
    final capturedAt = DateTime.tryParse(capturedAtText);
    if (capturedAt == null) {
      throw FormatException('Invalid capturedAt timestamp.');
    }

    final pluginsJson = _requiredList(json, 'plugins');
    final contributorsJson = _requiredList(json, 'contributors');

    return PluginHostHealthSnapshot(
      capturedAt: capturedAt.toUtc(),
      lifecycleState: _enumValue(
        PluginHostState.values,
        _requiredString(json, 'lifecycleState'),
        'lifecycleState',
      ),
      live: _requiredBool(json, 'live'),
      ready: _requiredBool(json, 'ready'),
      status: _enumValue(
        PluginHostCheckStatus.values,
        _requiredString(json, 'status'),
        'status',
      ),
      plugins: pluginsJson.map(_decodePlugin).toList(growable: false),
      contributors:
          contributorsJson.map(_decodeContributor).toList(growable: false),
    );
  }

  /// Decodes a JSON string created by [encode].
  PluginHostHealthSnapshot decode(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      rethrow;
    }
    if (decoded is! Map) {
      throw const FormatException('Health snapshot JSON must be an object.');
    }
    return fromJson(Map<String, Object?>.from(decoded));
  }

  PluginHostPluginHealth _decodePlugin(Object? value) {
    if (value is! Map) {
      throw const FormatException('Plugin health entry must be an object.');
    }
    final json = Map<String, Object?>.from(value);
    final rawState = json['state'];
    return PluginHostPluginHealth(
      pluginId: _requiredString(json, 'pluginId'),
      requirement: _enumValue(
        PluginHostPluginRequirement.values,
        _requiredString(json, 'requirement'),
        'plugin requirement',
      ),
      state: rawState == null
          ? null
          : _enumValue(
              PluginRuntimeState.values,
              _asString(rawState, 'plugin state'),
              'plugin state',
            ),
      status: _enumValue(
        PluginHostCheckStatus.values,
        _requiredString(json, 'status'),
        'plugin status',
      ),
      summary: _requiredString(json, 'summary'),
    );
  }

  PluginHostHealthCheck _decodeContributor(Object? value) {
    if (value is! Map) {
      throw const FormatException('Health contributor entry must be an object.');
    }
    final json = Map<String, Object?>.from(value);
    return PluginHostHealthCheck(
      id: _requiredString(json, 'id'),
      status: _enumValue(
        PluginHostCheckStatus.values,
        _requiredString(json, 'status'),
        'contributor status',
      ),
      summary: _requiredString(json, 'summary'),
    );
  }

  static T _enumValue<T extends Enum>(
    List<T> values,
    String name,
    String field,
  ) {
    for (final value in values) {
      if (value.name == name) return value;
    }
    throw FormatException('Unknown $field value: $name');
  }

  static String _requiredString(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is String) return value;
    throw FormatException('Missing or invalid "$key" string.');
  }

  static String _asString(Object? value, String field) {
    if (value is String) return value;
    throw FormatException('Invalid $field.');
  }

  static bool _requiredBool(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is bool) return value;
    throw FormatException('Missing or invalid "$key" boolean.');
  }

  static int _requiredInt(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is int) return value;
    throw FormatException('Missing or invalid "$key" integer.');
  }

  static List<Object?> _requiredList(Map<String, Object?> json, String key) {
    final value = json[key];
    if (value is List) return value.cast<Object?>();
    throw FormatException('Missing or invalid "$key" array.');
  }
}
