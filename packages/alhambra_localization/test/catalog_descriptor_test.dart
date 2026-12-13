import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('validates module catalog fallback and exposes immutable locales', () {
    final descriptor = LocalizationCatalogDescriptor(
      moduleId: 'commerce',
      supportedLocales: const [Locale('en'), Locale('id')],
      fallbackLocale: const Locale('en'),
    );
    expect(descriptor.moduleId, 'commerce');
    expect(descriptor.supportedLocales.map((e) => e.value), ['en', 'id']);
    expect(
      () => descriptor.supportedLocales.add(LocaleTag.parse('fr')),
      throwsUnsupportedError,
    );
  });
}
