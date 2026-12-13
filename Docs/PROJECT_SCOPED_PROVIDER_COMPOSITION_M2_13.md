# Project scoped provider composition M2.13

## Outcome

The legacy Project Management Riverpod tree can now receive one
`ProjectPortfolioLegacyStorageContext` override for all four known snapshot
repositories:

- created project portfolio records;
- portfolio saved-view/filter/table-column preferences;
- delivery-command filter/profile preferences;
- status-update vocabulary/audience preferences.

The repositories continue to own their existing serialization and notifier
behavior. Project creation, update, removal, saved-view mutations, filters,
sorting and table profile recommendation logic are not reimplemented here.

## Host composition

Override `projectSnapshotStorageContextProvider` once in the authenticated
Project `ProviderScope`:

```dart
ProviderScope(
  overrides: [
    projectSnapshotStorageContextProvider.overrideWithValue(
      ProjectPortfolioLegacyStorageContext(
        scope: authenticatedProjectScope,
        readSnapshot: hostSnapshotStore.read,
        writeSnapshot: hostSnapshotStore.write,
      ),
    ),
  ],
  child: const ProjectFeature(),
)
```

The host must create the context from one authenticated session and replace
the ProviderScope/container when tenant, workspace or principal changes. The
storage callbacks must enforce authorization and partition by all three scope
fields; the scope itself is not an authorization grant.

## Compatibility and security boundary

The provider defaults to the existing LocalDB adapters when no host context is
overridden. This preserves existing single-user/legacy applications but is not
a tenant-safe configuration. Multi-tenant hosts must override the context
before mounting Project routes or reading these repositories. The migration
helper from M2.12 remains separate: this provider binding does not implicitly
copy old LocalDB data. A host must run the M2.12 migration only after proving
ownership of the unscoped legacy data.

The old adapters remain available and are not deleted. No legacy LocalDB
encryption key is changed. The new host context is selected atomically across
all four stores, avoiding partial tenant binding between preference providers.

## Validation

Added provider composition tests assert all four repositories receive the
matching store from one host context and that the compatibility LocalDB
fallback remains when no override is provided. Tests and Flutter analysis were
not executed in this GitHub-only workflow; no CI pass is claimed.
