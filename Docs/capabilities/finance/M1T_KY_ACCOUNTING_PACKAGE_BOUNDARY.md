# Finance M1-T — ky_accounting package boundary and dependency audit

**Audited base:** `0fbb463cfe714781dd99416206435d77c7399385`  
**Branch:** `feat/finance-ky-accounting-package-boundary-m1t`  
**Status:** direct dependency declarations and transitional package boundary documented; standalone resolution is not yet proven.

## Findings

### 1. The package is not a pure domain package

The package combines Flutter screens/widgets and Riverpod application state alongside accounting models, posting workflows, exact journal/posting contracts and local persistence adapters. Its public barrel exports selected exact/legacy posting models, ports and coordinator; it does not make every internal file path a supported API.

### 2. Direct dependency declarations

The prior manifest declared only Flutter, crypto and the local `ky_money` package. The inspected package surface and the new M1-S export implementation require direct declarations for:

| Dependency | Responsibility |
|---|---|
| `flutter_riverpod` | Provider/application state |
| `intl` | Date and number formatting |
| `uuid` | Legacy/generated identifiers |
| `csv` | CSV serialization |
| `pdf` | PDF document construction |
| `printing` | PDF share/print integration |
| `share_plus` | CSV artifact sharing |
| `crypto` | Hash/fingerprint utilities |
| `ky_money` | Shared exact Money contract |

The manifest declares these dependencies directly, uses a Flutter lower bound compatible with `share_plus` 13.x, and sets `publish_to: none` until independent resolution and boundary verification are complete.

### 3. Unresolved legacy host dependency

The eight legacy local snapshot adapters audited under M1-G import:

`package:kaysir/services/local_database/local_storage_service.dart`

The audited package manifest does not declare `kaysir`, and no matching package source was found in the inspected Alhambra package tree. This milestone deliberately does not invent a Git/path dependency or package version.

This is a hard blocker to claiming standalone package resolution. The next storage-boundary milestone must replace this import with a host-injected Alhambra storage abstraction or isolate the adapters in a separately owned host integration package. Preserve existing snapshot keys, payloads, schema markers and historical fixtures.

### 4. Correct package composition

The desired separation is:

- **Domain:** Flutter-independent Accounting contracts, exact posting commands, validation and policy.
- **Persistence:** optional adapters such as `ky_accounting_sqlite`, implementing Accounting-owned ports.
- **Application/UI:** Flutter screens, Riverpod providers, navigation and export/share integrations.
- **Host integration:** trusted tenant/company context, authorization, key management and runtime composition.

Do not extract files by directory name alone. Before any move, trace imports/exports/parts, route registration/deep links, provider registration/overrides, JSON and database keys, backup/restore formats, tests and downstream package consumers.

### 5. Validation and limitations

- Manifest and documentation changes are source-reviewed against the audited base.
- No local Flutter/Dart SDK execution is claimed.
- `flutter pub get`, analyzer and tests remain required; the unresolved `kaysir` import is expected to block clean standalone resolution until migrated.
- No runtime source, persistence key, serializer, stored record, schema or migration changed.
- No package publication is authorized.

## Changed files

- `modules/finance/ky_accounting/pubspec.yaml`
- `modules/finance/ky_accounting/README.md`
- `modules/finance/AGENTS.md`
- `Docs/capabilities/finance/M1T_KY_ACCOUNTING_PACKAGE_BOUNDARY.md`
- `Docs/capabilities/finance/README.md`
