import 'package:flutter/widgets.dart';

/// A host-owned locale choice.
///
/// A system preference contains no explicit locale. Persistence and precedence
/// between account, user, workspace and device preferences remain host policy.
class LocalePreference {
  const LocalePreference.system()
      : locale = null,
        followsSystemLocale = true;

  LocalePreference.forLocale(Locale value)
      : locale = value,
        followsSystemLocale = false;

  final Locale? locale;
  final bool followsSystemLocale;

  @override
  bool operator ==(Object other) =>
      other is LocalePreference &&
      other.locale == locale &&
      other.followsSystemLocale == followsSystemLocale;

  @override
  int get hashCode => Object.hash(locale, followsSystemLocale);
}
