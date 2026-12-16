# Alhambra SDK

The Alhambra SDK is the extension-author-facing facade over Alhambra's stable
plugin API contracts. It deliberately does not expose the host's runtime
registries, module manager, process execution, or product-specific plugin
implementations.

## Getting started

Add the SDK as a dependency using the version and source appropriate to your
host's Alhambra release. In this repository, packages use local path dependencies
for coordinated development.

```yaml
dependencies:
  alhambra_sdk:
    path: ../alhambra_sdk
```

Import the public SDK:

```dart
import 'package:alhambra_sdk/alhambra_sdk.dart';
```

Implement `AlhambraPlugin` and provide stable `PluginMetadata`. See the
[Plugin Developer Guide](../../Docs/PLUGIN_DEVELOPER_GUIDE.md) for a complete
minimal plugin and host-composition example.

## Public package surface

- `alhambra_sdk.dart` is the primary extension-author import.
- `alhambra_extension.dart` remains a compatibility barrel for the same public
  plugin API contracts.
- `alhambra_platform.dart` exposes platform metadata models.
- Runtime registries, module orchestration, terminal process execution, and
  application-specific plugins belong to the embedding host or a separately
  versioned plugin package. They are not part of this SDK.

The SDK does not download, sandbox, or isolate plugin code. The host is
responsible for plugin selection, runtime composition, permissions, and trust.

## Compatibility

The package version in `pubspec.yaml` is the source of truth for the SDK
version constant. Public exports are compatibility-sensitive; keep examples
aligned with the declared SDK constraints. Consult the repository
[developer guidelines](../../Docs/DEVELOPER_GUIDELINES.md) and
[contributing guide](../../CONTRIBUTING.md) before changing public contracts.
