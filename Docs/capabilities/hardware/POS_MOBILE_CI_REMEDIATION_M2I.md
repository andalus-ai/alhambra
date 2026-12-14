# POS mobile CI remediation M2i

## Context

The POS mobile adapter teardown tests were merged in M2h, but the resulting CI run exposed validation failures that had been hidden while the Flutter SDK was unavailable locally.

## Findings and corrections

- The source-dependency-graph persistence fixture used escaped backslash-n text instead of actual newline characters. Its marker line-number assertion was therefore invalid. The fixture now uses real newlines; the architecture unit-test suite subsequently reported all 16 tests passing.
- Flutter 3.50 formally deprecates the in-SDK `package:flutter/material.dart` library. The POS mobile host now targets Flutter 3.50+ and uses the standalone `material_ui` package. The camera adapter only needs `package:flutter/widgets.dart`, keeping Material presentation out of the hardware adapter.
- Dart 3.14 formatting changes were applied to the mobile host and adapter source/tests. Analyzer control-flow lints were corrected, and the adapter's multiple-underscore callback parameter was simplified.
- The iOS smoke-host workflow now treats `ios/Podfile` as optional because the generated Flutter host may not include one. When present, the Podfile deployment target is updated; the Xcode project deployment target and camera usage description are still configured.

## Remaining validation

- Re-run the adapter and host formatting, analyzer, widget-test and native build workflows after these changes.
- The package architecture workflow's independent package-inventory validation still reports a large repository-wide backlog of unresolved package boundaries and dependency declarations. The source-graph unit-test fix does not resolve or suppress that separate inventory finding.
- A successful Android APK or iOS simulator build is not a physical-device test.
- The M2e physical-device release gate remains **HOLD** until Android and iOS device sessions record permission grant/denial/recovery, scan behavior, interruption handling and repeated-session teardown evidence.

## Scope

This remediation does not move legacy hardware code, add a device registry, change the existing POS hardware contracts, or claim production camera readiness.
