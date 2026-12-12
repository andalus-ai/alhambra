/// Minimal public entrypoint for compiled plugin activation and UI
/// contribution registration.
///
/// Hosts that need installation, recovery, or lifecycle orchestration APIs
/// should import the corresponding focused runtime entrypoints. This library
/// intentionally avoids pulling every optional runtime subsystem into a
/// simple plugin activation dependency.
library alhambra_plugin_runtime_core;

export 'src/extensions/extension_runtime.dart';
export 'src/plugins/plugin_manager.dart';
