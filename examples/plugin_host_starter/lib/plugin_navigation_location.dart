import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter/widgets.dart';

/// Stable, shareable location for a host-composed plugin destination.
///
/// Workspace IDs are part of workspace routes so a URL cannot silently
/// resolve the same plugin destination against a different workspace.
final class PluginNavigationLocation {
  const PluginNavigationLocation({
    required this.context,
    required this.pluginId,
    required this.contributionId,
    this.workspaceId,
    this.queryParameters = const {},
  });

  final NavigationContext context;
  final String? workspaceId;
  final String pluginId;
  final String contributionId;

  /// Non-sensitive presentation state only. Never place credentials,
  /// authorization claims, or private business payloads in a URL.
  final Map<String, String> queryParameters;

  @override
  bool operator ==(Object other) =>
      other is PluginNavigationLocation &&
      other.context == context &&
      other.workspaceId == workspaceId &&
      other.pluginId == pluginId &&
      other.contributionId == contributionId &&
      _sameQuery(queryParameters, other.queryParameters);

  @override
  int get hashCode {
    final keys = queryParameters.keys.toList()..sort();
    return Object.hash(
      context,
      workspaceId,
      pluginId,
      contributionId,
      Object.hashAll(
        keys.map((key) => Object.hash(key, queryParameters[key])),
      ),
    );
  }

  static bool _sameQuery(Map<String, String> a, Map<String, String> b) {
    if (a.length != b.length) return false;
    return a.entries.every((entry) => b[entry.key] == entry.value);
  }
}

/// Encodes and parses the canonical plugin navigation URL contract.
///
/// /home/plugins/{pluginId}/{contributionId}
/// /admin/plugins/{pluginId}/{contributionId}
/// /workspaces/{workspaceId}/plugins/{pluginId}/{contributionId}
final class PluginNavigationLocationCodec {
  const PluginNavigationLocationCodec();

  Uri encode(PluginNavigationLocation location) {
    final pluginId = _requireSegment(location.pluginId, 'pluginId');
    final contributionId =
        _requireSegment(location.contributionId, 'contributionId');
    final segments = switch (location.context) {
      NavigationContext.home => ['home', 'plugins', pluginId, contributionId],
      NavigationContext.admin => [
          'admin',
          'plugins',
          pluginId,
          contributionId,
        ],
      NavigationContext.workspace => [
          'workspaces',
          _requireSegment(location.workspaceId, 'workspaceId'),
          'plugins',
          pluginId,
          contributionId,
        ],
    };

    return Uri(
      pathSegments: segments,
      queryParameters: _normalizedQuery(location.queryParameters),
    );
  }

  PluginNavigationLocation? tryParse(Uri uri) {
    final scheme = uri.scheme.toLowerCase();
    if (uri.hasFragment ||
        (uri.hasScheme &&
            ((scheme != 'http' && scheme != 'https') || !uri.hasAuthority)) ||
        (uri.hasAuthority && (!uri.hasScheme || uri.userInfo.isNotEmpty))) {
      return null;
    }
    final segments = uri.pathSegments;
    NavigationContext context;
    String? workspaceId;
    String pluginId;
    String contributionId;

    if (segments.length == 4 &&
        segments[0] == 'home' &&
        segments[1] == 'plugins') {
      context = NavigationContext.home;
      pluginId = segments[2];
      contributionId = segments[3];
    } else if (segments.length == 4 &&
        segments[0] == 'admin' &&
        segments[1] == 'plugins') {
      context = NavigationContext.admin;
      pluginId = segments[2];
      contributionId = segments[3];
    } else if (segments.length == 5 &&
        segments[0] == 'workspaces' &&
        segments[2] == 'plugins') {
      context = NavigationContext.workspace;
      workspaceId = segments[1];
      pluginId = segments[3];
      contributionId = segments[4];
    } else {
      return null;
    }

    final query = uri.queryParameters;
    if (pluginId.trim().isEmpty ||
        pluginId.length > 128 ||
        contributionId.trim().isEmpty ||
        contributionId.length > 128 ||
        (workspaceId != null &&
            (workspaceId.trim().isEmpty || workspaceId.length > 128)) ||
        query.length > 32 ||
        query.entries.any(
          (entry) =>
              entry.key.trim().isEmpty ||
              entry.key.length > 64 ||
              entry.value.length > 512,
        )) {
      return null;
    }

    return PluginNavigationLocation(
      context: context,
      workspaceId: workspaceId,
      pluginId: pluginId,
      contributionId: contributionId,
      queryParameters: Map.unmodifiable(query),
    );
  }

  String _requireSegment(String? value, String field) {
    final normalized = value?.trim() ?? '';
    if (normalized.isEmpty) {
      throw ArgumentError.value(value, field, 'Must not be empty.');
    }
    if (normalized.length > 128) {
      throw ArgumentError.value(value, field, 'Must not exceed 128 characters.');
    }
    return normalized;
  }

  Map<String, String>? _normalizedQuery(Map<String, String> query) {
    if (query.isEmpty) return null;
    final result = <String, String>{};
    for (final entry in query.entries) {
      final key = entry.key.trim();
      if (key.isEmpty || key.length > 64 || entry.value.length > 512) {
        throw ArgumentError.value(
          entry.key,
          'queryParameters',
          'Keys must be 1-64 characters and values at most 512 characters.',
        );
      }
      result[key] = entry.value;
      if (result.length > 32) {
        throw ArgumentError.value(
          query,
          'queryParameters',
          'At most 32 query parameters are supported.',
        );
      }
    }
    return result;
  }
}

/// Flutter Router adapter for hosts that want deep-link parsing and URL
/// restoration without coupling alhambra_ui to plugin runtime.
final class PluginNavigationRouteInformationParser
    extends RouteInformationParser<PluginNavigationLocation> {
  PluginNavigationRouteInformationParser({
    PluginNavigationLocationCodec codec = const PluginNavigationLocationCodec(),
    this.initialLocation,
  }) : _codec = codec;

  final PluginNavigationLocationCodec _codec;
  final PluginNavigationLocation? initialLocation;

  @override
  Future<PluginNavigationLocation> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    final uri = routeInformation.uri;
    if ((uri.path.isEmpty || uri.path == '/') &&
        uri.queryParameters.isEmpty &&
        !uri.hasFragment &&
        initialLocation != null) {
      return initialLocation!;
    }
    final location = _codec.tryParse(uri);
    if (location == null) {
      throw FormatException(
        'Unsupported Alhambra plugin navigation route: '
        '${routeInformation.uri}',
      );
    }
    return location;
  }

  @override
  RouteInformation restoreRouteInformation(
    PluginNavigationLocation configuration,
  ) {
    return RouteInformation(uri: _codec.encode(configuration));
  }
}
