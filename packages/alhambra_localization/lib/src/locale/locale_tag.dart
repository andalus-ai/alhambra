import 'package:flutter/widgets.dart';

/// A validated BCP 47 language, optional script, and optional region tag.
///
/// This initial value object intentionally supports the language-script-region
/// subset used by application locale selection. Variants and extensions are
/// rejected rather than silently discarded.
class LocaleTag {
  LocaleTag._({
    required this.language,
    this.script,
    this.region,
  });

  factory LocaleTag.fromLocale(Locale locale) {
    return LocaleTag.parse(_join([
      locale.languageCode,
      if (locale.scriptCode != null && locale.scriptCode!.isNotEmpty)
        locale.scriptCode!,
      if (locale.countryCode != null && locale.countryCode!.isNotEmpty)
        locale.countryCode!,
    ]));
  }

  factory LocaleTag.parse(String value) {
    final normalized = value.trim().replaceAll('_', '-');
    final parts = normalized.split('-');
    if (parts.isEmpty || parts.first.isEmpty) {
      throw FormatException('Locale language subtag is required.', value);
    }

    final language = parts.first.toLowerCase();
    if (!RegExp(r'^[a-zA-Z]{2,8}$').hasMatch(parts.first)) {
      throw FormatException('Invalid locale language subtag.', value);
    }

    String? script;
    String? region;
    var index = 1;

    if (index < parts.length &&
        RegExp(r'^[a-zA-Z]{4}$').hasMatch(parts[index])) {
      final raw = parts[index++];
      script = '${raw[0].toUpperCase()}${raw.substring(1).toLowerCase()}';
    }

    if (index < parts.length &&
        (RegExp(r'^[a-zA-Z]{2}$').hasMatch(parts[index]) ||
            RegExp(r'^[0-9]{3}$').hasMatch(parts[index]))) {
      region = parts[index++].toUpperCase();
    }

    if (index != parts.length) {
      throw FormatException(
        'Unsupported or invalid locale subtag: ${parts[index]}.',
        value,
      );
    }

    return LocaleTag._(
      language: language,
      script: script,
      region: region,
    );
  }

  final String language;
  final String? script;
  final String? region;

  String get value => _join([
        language,
        if (script != null) script!,
        if (region != null) region!,
      ]);

  Locale toLocale() => Locale.fromSubtags(
        languageCode: language,
        scriptCode: script,
        countryCode: region,
      );

  String get intlLocale => [
        language,
        if (script != null) script!,
        if (region != null) region!,
      ].join('_');

  bool hasSameLanguage(LocaleTag other) => language == other.language;

  bool hasSameLanguageAndScript(LocaleTag other) =>
      language == other.language && script == other.script;

  @override
  bool operator ==(Object other) =>
      other is LocaleTag &&
      language == other.language &&
      script == other.script &&
      region == other.region;

  @override
  int get hashCode => Object.hash(language, script, region);

  @override
  String toString() => value;

  static String _join(List<String> parts) => parts.join('-');
}
