import 'package:flutter/widgets.dart';

import '../locale/locale_tag.dart';

/// Describes a module-owned catalog without loading or owning its translations.
///
/// A host may use descriptors to validate which optional modules contribute
/// resources. The actual generated LocalizationsDelegate remains module-owned.
class LocalizationCatalogDescriptor {
  LocalizationCatalogDescriptor({
    required this.moduleId,
    required Iterable<Locale> supportedLocales,
    required Locale fallbackLocale,
  })  : supportedLocales = List.unmodifiable(
          supportedLocales.map(LocaleTag.fromLocale),
        ),
        fallbackLocale = LocaleTag.fromLocale(fallbackLocale) {
    if (moduleId.trim().isEmpty) {
      throw ArgumentError.value(moduleId, 'moduleId', 'Must not be empty.');
    }
    if (this.supportedLocales.isEmpty) {
      throw ArgumentError.value(
        supportedLocales,
        'supportedLocales',
        'At least one locale is required.',
      );
    }
    if (!this.supportedLocales.contains(this.fallbackLocale)) {
      throw ArgumentError.value(
        fallbackLocale,
        'fallbackLocale',
        'Must be included in supportedLocales.',
      );
    }
  }

  final String moduleId;
  final List<LocaleTag> supportedLocales;
  final LocaleTag fallbackLocale;
}
