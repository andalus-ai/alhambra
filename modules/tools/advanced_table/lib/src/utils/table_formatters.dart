/// A column's raw cell value in, display string out. Assign to
/// `TableColumnConfig.formatter` to format the default (non-`cellBuilder`)
/// text rendering — currency, dates, percentages, etc — without writing a
/// custom `cellBuilder` for every such column.
typedef ValueFormatter = String Function(dynamic value);

/// Ready-made formatters for the common cases. Deliberately dependency-free
/// (no `package:intl`) to keep this package's own dependency footprint at
/// just the Flutter SDK — these cover the common patterns; reach for
/// `intl` yourself via a custom [ValueFormatter] if you need full locale-
/// aware formatting (e.g. non-Gregorian calendars, RTL numeral systems).
class TableFormatters {
  /// `1234.5` -> `"$1,234.50"`. [decimalDigits] of `0` drops the decimal
  /// point entirely (`"$1,235"`, rounded).
  static ValueFormatter currency({String symbol = '\$', int decimalDigits = 2}) {
    return (value) {
      final n = _toNum(value);
      if (n == null) return value?.toString() ?? '';
      final fixed = n.toStringAsFixed(decimalDigits);
      final parts = fixed.split('.');
      final withThousands = _withThousandsSeparator(parts[0]);
      return parts.length > 1 ? '$symbol$withThousands.${parts[1]}' : '$symbol$withThousands';
    };
  }

  /// `1234567` -> `"1,234,567"`.
  static ValueFormatter number({int decimalDigits = 0}) {
    return (value) {
      final n = _toNum(value);
      if (n == null) return value?.toString() ?? '';
      final fixed = n.toStringAsFixed(decimalDigits);
      final parts = fixed.split('.');
      final withThousands = _withThousandsSeparator(parts[0]);
      return parts.length > 1 ? '$withThousands.${parts[1]}' : withThousands;
    };
  }

  /// `0.256` -> `"25.6%"`. Set [alreadyScaled] to true if your value is
  /// already `0`-`100` rather than `0`-`1` (i.e. skip the ×100).
  static ValueFormatter percent({int decimalDigits = 1, bool alreadyScaled = false}) {
    return (value) {
      final n = _toNum(value);
      if (n == null) return value?.toString() ?? '';
      final scaled = alreadyScaled ? n : n * 100;
      return '${scaled.toStringAsFixed(decimalDigits)}%';
    };
  }

  /// Formats a [DateTime] (or an ISO-8601 `String`/millisecond `int`
  /// epoch — anything `DateTime`-coercible) using a small token-based
  /// [pattern]: `yyyy`, `MM`, `dd`, `HH`, `mm`, `ss`. Unrecognized tokens
  /// pass through unchanged, so e.g. `'yyyy-MM-dd'` or `'MM/dd/yyyy'` or
  /// `'dd.MM.yyyy HH:mm'` all work.
  static ValueFormatter date({String pattern = 'yyyy-MM-dd'}) {
    return (value) {
      final dt = _toDateTime(value);
      if (dt == null) return value?.toString() ?? '';
      String two(int n) => n.toString().padLeft(2, '0');
      return pattern
          .replaceAll('yyyy', dt.year.toString().padLeft(4, '0'))
          .replaceAll('MM', two(dt.month))
          .replaceAll('dd', two(dt.day))
          .replaceAll('HH', two(dt.hour))
          .replaceAll('mm', two(dt.minute))
          .replaceAll('ss', two(dt.second));
    };
  }

  static num? _toNum(dynamic value) {
    if (value == null) return null;
    if (value is num) return value;
    return num.tryParse(value.toString());
  }

  static DateTime? _toDateTime(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    return DateTime.tryParse(value.toString());
  }

  static String _withThousandsSeparator(String integerPart) {
    final negative = integerPart.startsWith('-');
    final digits = negative ? integerPart.substring(1) : integerPart;
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
      buffer.write(digits[i]);
    }
    return negative ? '-$buffer' : buffer.toString();
  }
}
