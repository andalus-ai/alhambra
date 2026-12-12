import 'dart:async';

import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

/// Projects runtime-owned plugin navigation into Alhambra UI shell models.
///
/// This adapter belongs to the application host, not alhambra_ui: the UI
/// package remains independent from plugin runtime implementation details.
final class PluginNavigationController extends ChangeNotifier
    implements NavigationService {
  PluginNavigationController({
    required this.runtime,
    required this.context,
  }) {
    runtime.navigation.addListener(_onNavigationChanged);
    _reconcileSelection();
  }

  final ExtensionRuntime runtime;
  final NavigationContext context;

  String? _selectedContributionId;
  bool _disposed = false;

  String? get selectedContributionId => _selectedContributionId;

  List<NavigationSection> get sections {
    return runtime.navigation.groupsForContext(context).map((group) {
      final items = runtime.navigation
          .itemsForGroup(group.id, context: context)
          .map(
            (contribution) => NavigationItem(
              id: contribution.id,
              label: contribution.label,
              icon: contribution.icon,
              metadata: {
                'pluginId': contribution.ownerId,
                'pluginNavigation': true,
              },
            ),
          )
          .toList(growable: false);
      return NavigationSection(
        id: group.id,
        label: group.title,
        items: items,
      );
    }).where((section) => section.items.isNotEmpty).toList(growable: false);
  }

  Future<void> navigateTo(NavigationItem item) async {
    // Always resolve against the live registry. A menu item may have become
    // stale between rendering and the click callback.
    final contribution = runtime.navigation.get(item.id);
    if (contribution == null ||
        !contribution.contexts.contains(context)) {
      _reconcileSelection();
      return;
    }

    final action = contribution.action;
    if (action != null) {
      await action(_navigationBuildContext);
    }

    if (contribution.viewId != null &&
        runtime.views.get(contribution.viewId!)?.ownerId ==
            contribution.ownerId) {
      _selectedContributionId = contribution.id;
      _notifyIfAlive();
    }
  }

  // Navigation actions receive a BuildContext. Hosts that need context-aware
  // actions should supply a navigator/command adapter instead of relying on
  // this placeholder context.
  BuildContext get _navigationBuildContext =>
      _fallbackContext ?? _FallbackBuildContext.current;

  BuildContext? _fallbackContext;

  /// Registers the current host context for action contributions.
  void updateBuildContext(BuildContext context) {
    _fallbackContext = context;
  }

  Widget buildSelectedView(BuildContext context) {
    final selectedId = _selectedContributionId;
    if (selectedId == null) {
      return const Center(child: Text('Select a plugin destination.'));
    }

    final contribution = runtime.navigation.get(selectedId);
    if (contribution == null ||
        !contribution.contexts.contains(this.context)) {
      _reconcileSelection();
      return const Center(child: Text('This plugin destination is unavailable.'));
    }

    final viewId = contribution.viewId;
    if (viewId == null) {
      return const Center(child: Text('This destination has no view.'));
    }

    final view = runtime.views.get(viewId);
    if (view == null || view.ownerId != contribution.ownerId) {
      return const Center(child: Text('The contributed view is unavailable.'));
    }

    try {
      return view.builder(context);
    } catch (_) {
      return const Center(child: Text('The plugin view could not be rendered.'));
    }
  }

  void _onNavigationChanged() {
    _reconcileSelection();
  }

  void _reconcileSelection() {
    final current = _selectedContributionId == null
        ? null
        : runtime.navigation.get(_selectedContributionId!);
    if (current != null &&
        current.contexts.contains(context) &&
        (current.viewId == null ||
            runtime.views.get(current.viewId!)?.ownerId == current.ownerId)) {
      return;
    }

    final next = runtime.navigation.groupsForContext(context)
        .expand((group) => runtime.navigation.itemsForGroup(
              group.id,
              context: context,
            ))
        .firstWhere(
          (item) =>
              item.viewId != null &&
              runtime.views.get(item.viewId!)?.ownerId == item.ownerId,
          orElse: () => _NoNavigationContribution.instance,
        );
    final nextId = identical(next, _NoNavigationContribution.instance)
        ? null
        : next.id;
    if (_selectedContributionId == nextId) return;
    _selectedContributionId = nextId;
    _notifyIfAlive();
  }

  void _notifyIfAlive() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    runtime.navigation.removeListener(_onNavigationChanged);
    _fallbackContext = null;
    super.dispose();
  }
}

final class _NoNavigationContribution extends NavigationContribution {
  static const instance = _NoNavigationContribution();

  const _NoNavigationContribution()
      : super(
          id: '',
          ownerId: '',
          groupId: '',
          label: '',
        );
}

abstract final class _FallbackBuildContext {
  static BuildContext get current =>
      throw StateError('No host BuildContext has been registered.');
}
