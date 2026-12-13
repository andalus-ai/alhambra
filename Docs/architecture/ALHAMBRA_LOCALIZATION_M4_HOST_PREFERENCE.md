# Alhambra Localization M4 — Host Preference and Runtime Switching

**Status:** implementation in draft PR  
**Scope:** standalone Flutter host locale preference lifecycle  
**Depends on:** M1 shared locale contracts, M2 federated catalogs and M3 host catalog integration

## Ownership

The application host owns the user's effective locale preference and persistence. The shared `alhambra_localization` package remains free of Hive, Riverpod and application storage. The host reuses its existing `alhambra_prefs` Hive box.

## Preference contract

- Missing or `system` preference follows Flutter's device locale list.
- An explicit locale is stored as a normalized BCP 47 language/script/region tag.
- Only exact locales shipped by the host may be selected.
- A malformed or no-longer-supported persisted locale safely falls back to system mode; it is never silently mapped to an unrelated language.
- `MaterialApp.locale == null` means system locale resolution; an explicit selection is supplied directly.
- Writes are serialized and the latest user selection wins in the in-process controller.
- Persistence failures propagate to the caller and do not publish an unpersisted state.

## UI and accessibility

The language settings page exposes system language and each host-supported locale. Language names are displayed as native names. The host toolbar exposes the settings route on all form factors. Flutter's generated delegates remain the source of translated shell labels.

## Boundaries and limitations

- This is a host adapter, not a new localization engine or a shared global preference.
- Preference is device/app-local, not account-, workspace- or tenant-synchronized.
- This does not set timezone, currency, measurement, calendar or jurisdiction.
- RTL readiness of all custom shell content remains a separate test milestone.
- If a host later adds catalogs with different locale coverage, it must resolve a compatible locale per delegate or use a tested fallback adapter.

## Validation

The provider tests cover system default, persistence/restore, unsupported/malformed stored values, selection validation and rapid consecutive selections. Full Flutter generation, analyzer and widget tests must run in an environment with the repository's local path dependencies available.
