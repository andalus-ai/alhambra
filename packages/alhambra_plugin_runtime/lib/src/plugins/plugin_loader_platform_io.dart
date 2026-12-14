import 'dart:convert';
import 'dart:io';

import 'discovered_plugin.dart';
import 'extension_manifest.dart';

List<String> get pluginDirectories {
  final home =
      Platform.environment['HOME'] ?? Platform.environment['USERPROFILE'] ?? '';
  return [
    '${Directory.current.path}/.alhambra/plugins',
    '${Directory.current.path}/plugins',
    '$home/.alhambra/extensions',
    '$home/.andalus/extensions',
  ];
}

Future<List<DiscoveredPlugin>> scanPlugins() async {
  final discovered = <DiscoveredPlugin>[];
  for (final path in pluginDirectories) {
    final dir = Directory(path);
    if (!dir.existsSync()) continue;
    try {
      final entities = await dir.list().toList();
      for (final entity in entities) {
        if (entity is! Directory) continue;
        final manifestFile = File('${entity.path}/plugin.json');
        if (!manifestFile.existsSync()) continue;
        try {
          final content = await manifestFile.readAsString();
          final json = jsonDecode(content) as Map<String, dynamic>;
          discovered.add(DiscoveredPlugin(
            manifest: ExtensionManifest.fromJson(json),
            directoryPath: entity.path,
          ));
        } catch (_) {
          // Invalid plugin manifests are skipped during best-effort discovery.
        }
      }
    } catch (_) {
      // An inaccessible discovery root does not prevent other roots.
    }
  }
  return List<DiscoveredPlugin>.unmodifiable(discovered);
}
