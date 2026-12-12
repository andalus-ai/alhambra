import 'package:alhambra_plugin_api/alhambra_plugin_api.dart'
    hide NavigationService;
import 'package:alhambra_plugin_runtime/alhambra_plugin_runtime.dart';
import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

import 'plugin_navigation_location.dart';

/// Projects runtime-owned plugin navigation into Alhambra UI shell models.
///
/// This adapter belongs to the application host, not alhambra_ui: the UI
/// package remains independent from plugin runtime implementation details.
final class PluginNavigationController extends ChangeNotifier
    implements NavigationService {
  PluginNavigationController({
    required this.runtime,
    required this.context,
    this.workspaceId,
    this.buildContext,
    this.routeAliases = const PluginNavigationRouteAliases.empty(),
  }) {
    runtime.navigation.addListener(_onNavigationChanged);
    _reconcileSelection();
  }

  final ExtensionRuntime runtime;
  final NavigationContext context;
  final String? workspaceId;
  final BuildContext Function()? buildContext;
  final PluginNavigationRouteAliases routeAliases;
  static const _locationCodec = PluginNavigationLocationCodec();
  Map<String, String> _selectedQueryParameters = const {};

  String? _selectedContributionId;
  bool _disposed = false;

  String? get selectedContributionId => _selectedContributionId;

  Uri? get currentUri {
    final id = _selectedContributionId;
    if (id == null) return null;
    final contribution = runtime.navigation.get(id);
    if (contribution == null) return null;
    if (context == NavigationContext.workspace &&
        (workspaceId == null || workspaceId!.trim().isEmpty)) {
      return null;
    }
    return _locationCodec.encode(
      PluginNavigationLocation(
        context: context,
        workspaceId: workspaceId,
        pluginId: contribution.ownerId,
        contributionId: contribution.id,
        queryParameters: _selectedQueryParameters,
      ),
    );
  }

  /// Restores a destination from a deep link without executing plugin actions.
  /// The live registry and active shell/workspace must match the URL.
  bool restoreLocation(Uri uri) {
    final parsed = _locationCodec.tryParse(uri);
    if (parsed == null || parsed.context != context) return false;
    // Alias resolution is host-configured and one-step. The resulting identity
    // is still checked against the active scope and live plugin owner below.
    final location = routeAliases.resolve(parsed);
    if (context == NavigationContext.workspace &&
        location.workspaceId != workspaceId) {
      return false;
    }
    final contribution = runtime.navigation.get(location.contributionId);
    if (contribution == null ||
        contribution.ownerId != location.pluginId ||
        !contribution.contexts.contains(context)) {
      return false;
    }
    _selectedContributionId = contribution.id;
    _selectedQueryParameters = location.queryParameters;
    _notifyIfAlive();
    return true;
  }

  List<NavigationSection> get sections {
    return runtime.navigation.groupsForContext(context).map((group) {
      final items = runtime.navigation
          .itemsForGroup(group.id, context: context)
          .map(
            (contribution) => NavigationItem(
              id: contribution.id,
              label: contribution.label,
              icon: contribution.icon,
              route: _routeFor(contribution),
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

  String? _routeFor(NavigationContribution contribution) {
    if (context == NavigationContext.workspace &&
        (workspaceId == null || workspaceId!.trim().isEmpty)) {
      return null;
    }
    return _locationCodec
        .encode(
          PluginNavigationLocation(
            context: context,
            workspaceId: workspaceId,
            pluginId: contribution.ownerId,
            contributionId: contribution.id,
          ),
        )
        .toString();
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

    final commandId = contribution.commandId;
    final action = contribution.action;
    if (commandId != null && action != null) {
      throw StateError(
        'Navigation contribution "${contribution.id}" has ambiguous dispatch.',
      );
    }
    if (commandId != null || action != null) {
      final contextProvider = buildContext;
      if (contextProvider == null) {
        throw StateError(
          'A host BuildContext provider is required for navigation actions.',
        );
      }
      final hostContext = contextProvider();
      if (commandId != null) {
        if (runtime.commands.ownerOf(commandId) != contribution.ownerId ||
            !runtime.commands.contains(commandId)) {
          throw StateError(
            'Navigation command "$commandId" is missing or owned by another plugin.',
          );
        }
        await runtime.commands.execute(
          commandId,
          CommandContext(context: hostContext),
        );
      } else {
        await action!(hostContext);
      }
    }

    // An async action may have outlived its plugin. Re-read the contribution
    // after awaiting it rather than trusting the captured object.
    final current = runtime.navigation.get(item.id);
    if (current == null ||
        current.ownerId != contribution.ownerId ||
        !current.contexts.contains(context) ||
        (commandId != null &&
            runtime.commands.ownerOf(commandId) != contribution.ownerId)) {
      _reconcileSelection();
      return;
    }

    _selectedContributionId = current.id;
    _selectedQueryParameters = const {};
    _notifyIfAlive();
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
      return const Center(
        child: Text('This plugin destination is unavailable.'),
      );
    }

    final viewId = contribution.viewId;
    if (viewId == null) {
      return const Center(child: Text('This destination has no view.'));
    }

    final view = runtime.views.get(viewId);
    if (view == null || view.ownerId != contribution.ownerId) {
      return const Center(
        child: Text('The contributed view is unavailable.'),
      );
    }

    try {
      return view.builder(context);
    } catch (_) {
      return const Center(
        child: Text('The plugin view could not be rendered.'),
      );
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
        .expand(
          (group) => runtime.navigation.itemsForGroup(
            group.id,
            context: context,
          ),
        )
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
    _selectedQueryParameters = const {};
    _notifyIfAlive();
  }

  void _notifyIfAlive() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    runtime.navigation.removeListener(_onNavigationChanged);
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
