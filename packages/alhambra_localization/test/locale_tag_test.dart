import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LocaleTag', () {
    test('canonicalizes language, script and region casing', () {
      expect(LocaleTag.parse('ZH_hans_cn').value, 'zh-Hans-CN');
      expect(LocaleTag.parse('id_id').value, 'id-ID');
    });

    test('round trips Flutter Locale subtags', () {
      final tag = LocaleTag.fromLocale(
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'TW',
        ),
      );
      expect(tag.value, 'zh-Hant-TW');
      expect(tag.toLocale().scriptCode, 'Hant');
    });

    test('rejects variants and extensions instead of discarding them', () {
      expect(
        () => LocaleTag.parse('en-US-u-ca-buddhist'),
        throwsFormatException,
      );
      expect(
        () => LocaleTag.parse('x-private'),
        throwsFormatException,
      );
    });
  });
}
