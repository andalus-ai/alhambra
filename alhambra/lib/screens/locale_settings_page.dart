import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/translations/app_localizations.dart';
import '../providers/locale_preference_provider.dart';

class LocaleSettingsPage extends ConsumerWidget {
  const LocaleSettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppLocalizations.of(context)!;
    final preference = ref.watch(localePreferenceProvider);
    final selectedValue = preference.locale?.toLanguageTag() ?? 'system';

    return Scaffold(
      appBar: AppBar(title: Text(strings.languageSettingsTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DropdownButtonFormField<String>(
            value: selectedValue,
            decoration: InputDecoration(
              labelText: strings.languageSettingsLabel,
              border: const OutlineInputBorder(),
            ),
            items: [
              DropdownMenuItem(
                value: 'system',
                child: Text(strings.followSystemLanguage),
              ),
              for (final locale in AppLocalizations.supportedLocales)
                DropdownMenuItem(
                  value: locale.toLanguageTag(),
                  child: Text(_displayName(strings, locale.languageCode)),
                ),
            ],
            onChanged: (value) {
              if (value == null) return;
              final locale = value == 'system'
                  ? null
                  : AppLocalizations.supportedLocales.firstWhere(
                      (item) => item.toLanguageTag() == value,
                    );
              try {\n                await ref.read(localePreferenceProvider.notifier).select(locale);\n              } catch (_) {\n                if (context.mounted) {\n                  ScaffoldMessenger.of(context).showSnackBar(\n                    SnackBar(content: Text(strings.languageSettingsSaveError)),\n                  );\n                }\n              }
            },
          ),
          const SizedBox(height: 12),
          Text(
            strings.languageSettingsHelp,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  String _displayName(AppLocalizations strings, String languageCode) {
    return switch (languageCode) {
      'en' => strings.languageEnglish,
      'id' => strings.languageIndonesian,
      'ar' => strings.languageArabic,
      _ => languageCode,
    };
  }
}
