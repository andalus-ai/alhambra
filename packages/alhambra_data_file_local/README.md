# alhambra_data_file_local

Optional Flutter adapter implementing the shared `alhambra_data.FileStore`
contract with `path_provider` and `dart:io`.

## Ownership and composition

The adapter stores binary file contents below the application documents
directory, under `alhambra_files/<id>/<name>`. It returns a
`FileReference` from upload and requires that reference for download/delete.

```yaml
dependencies:
  alhambra_data:
    path: ../alhambra_data
  alhambra_data_file_local:
    path: ../alhambra_data_file_local
```

Create the adapter during Flutter host bootstrap:

```dart
final files = await LocalFileStore.create();
// Inject files wherever the host requires FileStore.
```

For deterministic tests or a host-selected directory, construct
`LocalFileStore(rootDirectory)` with an already-created `Directory`.
Use `InMemoryFileStore` from `alhambra_data` when a test should not perform
filesystem I/O.

## Host responsibilities and limitations

- The host owns authorization, reference ownership, retention, quotas,
  backup/restore, encryption-at-rest and synchronization.
- Treat upload names and references as trusted inputs only after validating
  them at the host boundary. The current implementation composes filesystem
  paths from the supplied reference ID and name; it is not a path-traversal
  defense or an authorization layer.
- The generated ID is timestamp-plus-instance-counter based. It is not a
  cryptographic identifier or a cross-process uniqueness guarantee.
- Files are written directly; the adapter does not promise atomic replacement,
  crash-safe staging, content hashing, deduplication or bounded streaming.
- The package uses `dart:io` and a Flutter path-provider lookup. Do not infer
  web support from the Dart SDK constraint.

## Verification

Run `flutter analyze` and `flutter test` from this package directory.
Focused package test: `test/local_file_store_test.dart`. These tests use a
temporary directory and establish filesystem behavior in that test
environment, not native backup/restore, process-crash durability or every
platform's path-provider behavior.
