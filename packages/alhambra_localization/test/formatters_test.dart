import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats decimal values with locale-specific separators', () {
    final id = AlhambraLocaleFormatters.decimal(const Locale('id'));
    final en = AlhambraLocaleFormatters.decimal(const Locale('en'));
    expect(id.format(1234.5), isNot(en.format(1234.5)));
  });

  test('requires explicit currency code', () {
    final formatter = AlhambraLocaleFormatters.currency(
      const Locale('id'),
      currencyCode: 'IDR',
      decimalDigits: 0,
    );
    expect(formatter.format(12500), contains('IDR'));
  });
}
