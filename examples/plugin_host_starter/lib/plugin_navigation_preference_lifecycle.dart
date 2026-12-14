import 'dart:async';

import 'plugin_navigation_controller.dart';
import 'plugin_navigation_preference_store.dart';

/// Connects host navigation selection to its injected persistence store.
///
/// The controller remains responsible for workspace partitioning, stale-read
/// fencing, write serialization and route validation. This class only owns
/// lifecycle wiring and makes storage failures observable without breaking
/// navigation.
final class PluginNavigationPreferenceLifecycle {
  PluginNavigationPreferenceLifecycle({
    required PluginNavigationController controller,
    required this.store,
    this.onError,
  }) : _controller = controller {
    _controller.addListener(_onControllerChanged);
  }

  PluginNavigationController _controller;
  final PluginNavigationPreferenceStore store;
  final void Function(Object error, StackTrace stackTrace)? onError;
  bool _disposed = false;
  Future<void> _writeTail = Future<void>.value();

  void updateController(PluginNavigationController controller) {
    if (_disposed || identical(controller, _controller)) return;
    _controller.removeListener(_onControllerChanged);
    _controller = controller;
    _controller.addListener(_onControllerChanged);
  }

  Future<bool> restore() async {
    if (_disposed) return false;
    try {
      return await _controller.restoreSavedSelection(store);
    } catch (error, stackTrace) {
      _report(error, stackTrace);
      return false;
    }
  }

  Future<void> persist() {
    if (_disposed) return Future<void>.value();
    final operation = _writeTail.then((_) async {
      if (_disposed) return;
      try {
        await _controller.persistSelection(store);
      } catch (error, stackTrace) {
        _report(error, stackTrace);
      }
    });
    _writeTail = operation;
    return operation;
  }

  void _onControllerChanged() {
    unawaited(persist());
  }

  void _report(Object error, StackTrace stackTrace) {
    try {
      onError?.call(error, stackTrace);
    } catch (_) {
      // Diagnostics must never turn a preference failure into a host failure.
    }
  }

  Future<void> dispose() async {
    if (_disposed) return;
    await persist();
    _disposed = true;
    _controller.removeListener(_onControllerChanged);
  }
}
