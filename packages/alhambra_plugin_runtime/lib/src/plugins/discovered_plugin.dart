import 'extension_manifest.dart';

/// A discovered plugin manifest and its opaque host-owned location.
///
/// Paths are plain strings so startup planning remains independent of
/// `dart:io`. Hosts that inspect or load files should use a platform-specific
/// discovery adapter.
class DiscoveredPlugin {
  final ExtensionManifest manifest;
  final String directoryPath;

  const DiscoveredPlugin({
    required this.manifest,
    required this.directoryPath,
  });
}
