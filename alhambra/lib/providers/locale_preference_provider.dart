import 'package:alhambra_localization/alhambra_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../config/translations/app_localizations.dart';

const _localePreferenceKey = 'localization.localePreference.v1';

class LocalePreferenceState {
  const LocalePreferenceState.system() : locale = null;
  const LocalePreferenceState.explicit(this.locale);

  final Locale? locale;

  bool get followsSystemLocale => locale == null;

  String get storageValue => locale == null
      ? 'system'
      : LocaleTag.fromLocale(locale!).value;
}

final localePreferenceProvider =
    NotifierProvider<LocalePreferenceController, LocalePreferenceState>(
  LocalePreferenceController.new,
);

class LocalePreferenceController extends Notifier<LocalePreferenceState> {
  Future<void> _writes = Future<void>.value();
  int _revision = 0;

  @override
  LocalePreferenceState build() {
    final raw = Hive.box('alhambra_prefs').get(_localePreferenceKey);
    if (raw is! String || raw == 'system') {
      return const LocalePreferenceState.system();
    }

    try {
      final locale = LocaleTag.parse(raw).toLocale();
      if (!AppLocalizations.supportedLocales.contains(locale)) {
        return const LocalePreferenceState.system();
      }
      return LocalePreferenceState.explicit(locale);
    } on FormatException {
      return const LocalePreferenceState.system();
    }
  }

  Future<void> select(Locale? locale) {
    if (locale != null &&
        !AppLocalizations.supportedLocales.contains(locale)) {
      throw ArgumentError.value(locale, 'locale', 'Locale is not supported.');
    }

    final nextState = locale == null
        ? const LocalePreferenceState.system()
        : LocalePreferenceState.explicit(locale);
    final nextValue = nextState.storageValue;
    final revision = ++_revision;

    final write = _writes.then((_) async {
      await Hive.box('alhambra_prefs').put(_localePreferenceKey, nextValue);
      if (revision == _revision) state = nextState;
    });
    // Keep the queue usable after a failed write while still returning the
    // original failure to the caller that initiated it.
    _writes = write.catchError((Object _) {});
    return write;
  }
}
