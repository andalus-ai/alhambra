import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'plugin_navigation_controller.dart';
import 'plugin_navigation_location.dart';

/// Host-owned RouterDelegate that synchronizes plugin selection with Flutter's
/// route-information pipeline (including browser back/forward on web).
///
/// It deliberately does not live in alhambra_ui or plugin runtime.
final class PluginNavigationRouterDelegate
    extends RouterDelegate<PluginNavigationLocation>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<PluginNavigationLocation> {
  PluginNavigationRouterDelegate({
    required PluginNavigationController controller,
    required this.buildShell,
    required this.buildUnavailable,
  }) : _controller = controller {
    _lastKnownLocation = _locationFromController();
    _lastKnownContext = _controller.context;
    _lastKnownWorkspaceId = _controller.workspaceId;
    _controller.addListener(_onControllerChanged);
  }

  PluginNavigationController _controller;
  final WidgetBuilder buildShell;
  final Widget Function(
    BuildContext context,
    PluginNavigationLocation location,
  ) buildUnavailable;

  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  PluginNavigationLocation? _unavailableLocation;
  PluginNavigationLocation? _lastKnownLocation;
  late NavigationContext _lastKnownContext;
  String? _lastKnownWorkspaceId;
  bool _applyingRoute = false;
  bool _disposed = false;

  @override
  GlobalKey<NavigatorState> get navigatorKey => _navigatorKey;

  PluginNavigationController get controller => _controller;

  /// Rebinds the delegate when the host changes between Home and Admin scopes.
  void updateController(PluginNavigationController controller) {
    if (identical(controller, _controller)) return;
    _controller.removeListener(_onControllerChanged);
    _controller = controller;
    _unavailableLocation = null;
    _lastKnownLocation = _locationFromController();
    _lastKnownContext = _controller.context;
    _lastKnownWorkspaceId = _controller.workspaceId;
    _controller.addListener(_onControllerChanged);
    notifyListeners();
  }

  @override
  PluginNavigationLocation? get currentConfiguration =>
      _unavailableLocation ?? _locationFromController() ?? _lastKnownLocation;

  PluginNavigationLocation? _locationFromController() {
    final uri = _controller.currentUri;
    if (uri == null) return null;
    return const PluginNavigationLocationCodec().tryParse(uri);
  }

  @override
  Future<void> setNewRoutePath(PluginNavigationLocation configuration) async {
    _applyingRoute = true;
    try {
      final accepted = _controller.restoreLocation(
        const PluginNavigationLocationCodec().encode(configuration),
      );
      if (accepted) {
        _unavailableLocation = null;
        _lastKnownLocation = configuration;
      } else {
        // Keep the requested URL visible while rendering a safe unavailable
        // state. Never infer workspace membership from the route.
        _unavailableLocation = configuration;
      }
    } finally {
      _applyingRoute = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  Widget build(BuildContext context) {
    final unavailable = _unavailableLocation;
    final child = unavailable == null
        ? buildShell(context)
        : buildUnavailable(context, unavailable);

    return Navigator(
      key: _navigatorKey,
      pages: [
        MaterialPage<void>(
          key: ValueKey<Object>(
            unavailable ?? currentConfiguration ?? 'plugin-navigation-empty',
          ),
          name: currentConfiguration == null
              ? '/'
              : const PluginNavigationLocationCodec()
                  .encode(currentConfiguration!)
                  .toString(),
          child: child,
        ),
      ],
      onDidRemovePage: (_) {},
    );
  }

  @override
  Future<bool> popRoute() async {
    // Browser history is delivered through RouteInformationProvider and
    // setNewRoutePath. There is no in-app parent page in this single-page host.
    return false;
  }

  void _onControllerChanged() {
    if (_disposed || _applyingRoute) return;

    // A trusted host scope transition (for example, workspace A -> B) is not
    // plugin deactivation. Never preserve the previous scope's route as an
    // unavailable destination in the newly active workspace.
    final scopeChanged = _lastKnownContext != _controller.context ||
        _lastKnownWorkspaceId != _controller.workspaceId;
    _lastKnownContext = _controller.context;
    _lastKnownWorkspaceId = _controller.workspaceId;

    final current = _locationFromController();
    if (scopeChanged) {
      _unavailableLocation = null;
      _lastKnownLocation = current;
    } else if (current == null && _lastKnownLocation != null) {
      _unavailableLocation = _lastKnownLocation;
    } else {
      _unavailableLocation = null;
      _lastKnownLocation = current ?? _lastKnownLocation;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _controller.removeListener(_onControllerChanged);
    super.dispose();
  }
}
