import 'tenun_chart_definition.dart';

/// Converts a small, well-defined subset of legacy GChart maps to Tenun
/// without silently losing chart meaning.
abstract final class LegacyChartConfigAdapter {
  static const _supportedTypes = {'bar', 'line', 'area', 'pie'};
  static const _rootKeys = {
    'type', 'title', 'xAxis', 'series', 'color',
  };
  static const _seriesKeys = {'name', 'type', 'data', 'color'};
  static const _pointKeys = {'value', 'name'};

  /// Numeric arrays and {value, name} points are supported. Unknown options,
  /// mixed series types and point-level styling fail explicitly.
  static TenunChartDefinition toDefinition({
    required String id,
    required String title,
    required Map<dynamic, dynamic> legacyConfig,
    String? chartType,
  }) {
    _rejectUnknownKeys(legacyConfig, _rootKeys, 'chart');
    final configuredType = legacyConfig['type'];
    if (chartType != null && configuredType != null && configuredType != chartType) {
      throw ArgumentError.value(configuredType, 'type',
          'Configured type must match the requested chartType.');
    }
    final rawType = chartType ?? configuredType;
    if (rawType is! String || !_supportedTypes.contains(rawType)) {
      throw ArgumentError.value(
        rawType, 'chartType',
        'Supported chart types are bar, line, area and pie.',
      );
    }

    final resolvedTitle = _readTitle(title, legacyConfig['title']);
    final xAxis = _asMap(legacyConfig['xAxis'], 'xAxis');
    if (xAxis != null) {
      _rejectUnknownKeys(xAxis, {'type', 'data'}, 'xAxis');
      if (xAxis['type'] != null && xAxis['type'] != 'category') {
        throw ArgumentError.value(xAxis['type'], 'xAxis.type',
            'Only category axes are supported by this adapter.');
      }
    }
    final labels = _readLabels(xAxis?['data']);
    final rawSeries = legacyConfig['series'];
    if (rawSeries is! List || rawSeries.isEmpty) {
      throw ArgumentError.value(rawSeries, 'series', 'Must be a non-empty list.');
    }

    List<String>? inferredLabels;
    int? expectedDataLength;
    final series = <Map<String, dynamic>>[];
    for (var index = 0; index < rawSeries.length; index++) {
      final item = _asMap(rawSeries[index], 'series[$index]')!;
      _rejectUnknownKeys(item, _seriesKeys, 'series[$index]');
      final itemType = item['type'];
      if (itemType != null && itemType != rawType) {
        throw ArgumentError.value(itemType, 'series[$index].type',
            'Mixed chart types cannot be represented by this adapter.');
      }
      final name = item['name'];
      if (name != null && name is! String) {
        throw ArgumentError.value(name, 'series[$index].name');
      }
      final data = _readData(item['data'], index);
      expectedDataLength ??= data.values.length;
      if (data.values.length != expectedDataLength) {
        throw ArgumentError.value(data.values.length, 'series[$index].data',
            'All series must have the same number of points.');
      }
      if (data.labels != null) {
        if (labels != null && !_sameLabels(data.labels!, labels)) {
          throw ArgumentError.value(data.labels, 'series[$index].data',
              'Point labels must match xAxis.data.');
        }
        if (inferredLabels != null && !_sameLabels(data.labels!, inferredLabels!)) {
          throw ArgumentError.value(data.labels, 'series[$index].data',
              'Point labels must match across series.');
        }
        inferredLabels ??= data.labels;
      }
      if (labels != null && data.values.length != labels.length) {
        throw ArgumentError.value(data.values.length, 'series[$index].data',
            'Data length must match xAxis.data length.');
      }
      if (inferredLabels != null && data.values.length != inferredLabels.length) {
        throw ArgumentError.value(data.values.length, 'series[$index].data',
            'All series must have the same number of points.');
      }
      final output = <String, dynamic>{'data': data.values};
      if (name is String && name.trim().isNotEmpty) output['name'] = name.trim();
      final color = item['color'];
      if (color != null) {
        if (color is! String || color.trim().isEmpty) {
          throw ArgumentError.value(color, 'series[$index].color');
        }
        output['color'] = color;
      }
      series.add(output);
    }

    final categoryLabels = labels ?? inferredLabels;
    final json = <String, dynamic>{
      'type': rawType,
      'title': {'text': resolvedTitle},
      if (categoryLabels != null) 'xAxis': {'data': categoryLabels},
      'series': series,
    };
    final palette = legacyConfig['color'];
    if (palette != null) {
      if (palette is! List || palette.any((color) => color is! String)) {
        throw ArgumentError.value(palette, 'color', 'Must be a list of strings.');
      }
      json['theme'] = {'palette': List<String>.from(palette)};
    }
    return TenunChartDefinition(id: id, title: resolvedTitle, jsonConfig: json);
  }

  static String _readTitle(String fallback, dynamic value) {
    if (value == null) return fallback;
    if (value is String && value.trim().isNotEmpty) return value.trim();
    final map = _asMap(value, 'title');
    if (map != null) _rejectUnknownKeys(map, {'text'}, 'title');
    final text = map?['text'];
    if (text is String && text.trim().isNotEmpty) return text.trim();
    throw ArgumentError.value(value, 'title', 'Expected a title string or {text}.');
  }

  static List<String>? _readLabels(dynamic value) {
    if (value == null) return null;
    if (value is! List || value.any((item) => item is! String)) {
      throw ArgumentError.value(value, 'xAxis.data', 'Must be a list of strings.');
    }
    return List<String>.unmodifiable(value.cast<String>());
  }

  static ({List<double> values, List<String>? labels}) _readData(
    dynamic value, int seriesIndex,
  ) {
    if (value is! List || value.isEmpty) {
      throw ArgumentError.value(value, 'series[$seriesIndex].data');
    }
    final values = <double>[];
    List<String>? labels;
    for (var index = 0; index < value.length; index++) {
      final point = value[index];
      if (point is num) {
        final number = point.toDouble();
        if (!number.isFinite) {
          throw ArgumentError.value(point, 'series[$seriesIndex].data[$index]');
        }
        values.add(number);
        continue;
      }
      final map = _asMap(point, 'series[$seriesIndex].data[$index]')!;
      _rejectUnknownKeys(map, _pointKeys, 'series[$seriesIndex].data[$index]');
      final number = map['value'];
      if (number is! num || !number.toDouble().isFinite) {
        throw ArgumentError.value(number, 'series[$seriesIndex].data[$index].value');
      }
      final name = map['name'];
      if (name != null && name is! String) {
        throw ArgumentError.value(name, 'series[$seriesIndex].data[$index].name');
      }
      if (name is String) {
        labels ??= <String>[];
        labels.add(name);
      } else if (labels != null) {
        throw ArgumentError('Point labels must be supplied for every point.');
      }
      values.add(number.toDouble());
    }
    if (labels != null && labels.length != values.length) {
      throw ArgumentError('Point labels must be supplied for every point.');
    }
    return (values: List<double>.unmodifiable(values), labels: labels);
  }

  static bool _sameLabels(List<String> left, List<String> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  static Map<dynamic, dynamic>? _asMap(dynamic value, String path) {
    if (value == null) return null;
    if (value is Map) return value;
    throw ArgumentError.value(value, path, 'Must be an object.');
  }

  static void _rejectUnknownKeys(
    Map<dynamic, dynamic> value, Set<String> allowed, String path,
  ) {
    final unknown = value.keys.where(
      (key) => key is! String || !allowed.contains(key),
    );
    if (unknown.isNotEmpty) {
      throw ArgumentError.value(unknown.toList(), path,
          'Unsupported legacy options; migrate these explicitly.');
    }
  }
}
