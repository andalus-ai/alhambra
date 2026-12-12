import 'package:flutter/material.dart';

import '../navigation/navigation_service.dart';
import 'app_shell.dart';
import 'shell_config.dart';
import 'shell_controller.dart';

/// Layout preference for the Home experience.
///
/// [adaptive] uses two columns when sufficient width is available. An explicit
/// [twoColumn] preference still falls back to one column on compact screens.
enum HomeLayoutMode {
  adaptive,
  singleColumn,
  twoColumn,
}

/// Content supplied by the application host or independently composed modules.
///
/// These are presentation slots only. They do not imply that a module is
/// installed, that a user is authorized, or that its data has been loaded.
@immutable
final class HomeShellConfig {
  /// Shared application frame configuration (branding, navigation and actions).
  final ShellConfig shell;

  /// Optional host-composed welcome or personal context surface.
  final Widget? welcome;

  /// Optional shortcuts or quick actions supplied by the host.
  final List<Widget> quickActions;

  /// Main feature area, commonly a host-selected dashboard or assigned work view.
  final Widget? primaryContent;

  /// Supporting feature area, such as pinned modules or upcoming items.
  final Widget? secondaryContent;

  /// Optional recent activity surface.
  final Widget? activity;

  /// Optional notification summary surface.
  final Widget? notifications;

  /// Preferred content layout. Narrow viewports always use one column.
  final HomeLayoutMode layoutMode;

  /// Maximum width of the Home content region in logical pixels.
  final double maxContentWidth;

  /// Spacing between content sections in logical pixels.
  final double sectionSpacing;

  const HomeShellConfig({
    required this.shell,
    this.welcome,
    this.quickActions = const [],
    this.primaryContent,
    this.secondaryContent,
    this.activity,
    this.notifications,
    this.layoutMode = HomeLayoutMode.adaptive,
    this.maxContentWidth = 1440,
    this.sectionSpacing = 24,
  }) : assert(maxContentWidth > 0),
       assert(sectionSpacing >= 0);
}

/// Reusable end-user Home experience over Alhambra's shared [AppShell].
///
/// The host supplies module widgets and trusted navigation configuration.
/// Home owns only the presentation arrangement; feature modules remain
/// independent of this shell and may be mounted in other experiences.
class HomeShell extends StatelessWidget {
  final HomeShellConfig config;
  final ShellController? controller;
  final NavigationService? navigationService;

  const HomeShell({
    super.key,
    required this.config,
    this.controller,
    this.navigationService,
  });

  @override
  Widget build(BuildContext context) {
    return AppShell(
      config: config.shell,
      controller: controller,
      navigationService: navigationService,
      child: HomeContentLayout(config: config),
    );
  }
}

/// Responsive, shell-independent arrangement of Home contribution slots.
///
/// Use this widget independently when an application already owns its outer
/// navigation frame but wants Alhambra's Home content layout.
class HomeContentLayout extends StatelessWidget {
  final HomeShellConfig config;

  const HomeContentLayout({super.key, required this.config});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final useTwoColumns =
            config.layoutMode != HomeLayoutMode.singleColumn &&
            constraints.maxWidth >= 800 &&
            (config.primaryContent != null ||
                config.secondaryContent != null ||
                config.notifications != null);

        final mainColumn = _buildMainColumn();
        final supportingColumn = _buildSupportingColumn();

        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: config.maxContentWidth),
              child: useTwoColumns
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: mainColumn,
                        ),
                        SizedBox(width: config.sectionSpacing),
                        Expanded(
                          child: supportingColumn,
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (config.welcome case final welcome?) welcome,
                        if (config.quickActions.isNotEmpty) ...[
                          _QuickActions(items: config.quickActions),
                        ],
                        if (config.primaryContent case final primary?)
                          primary,
                        if (config.secondaryContent case final secondary?)
                          secondary,
                        if (config.activity case final activity?) activity,
                        if (config.notifications case final notifications?)
                          notifications,
                      ].expand(_withSpacing).toList(),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildMainColumn() => [
    if (config.welcome case final welcome?) welcome,
    if (config.quickActions.isNotEmpty)
      _QuickActions(items: config.quickActions),
    if (config.primaryContent case final primary?) primary,
    if (config.activity case final activity?) activity,
  ].expand(_withSpacing).toList();

  List<Widget> _buildSupportingColumn() => [
    if (config.secondaryContent case final secondary?) secondary,
    if (config.notifications case final notifications?) notifications,
  ].expand(_withSpacing).toList();

  Iterable<Widget> _withSpacing(Widget child) sync* {
    if (child != _firstVisibleChild) {
      yield SizedBox(height: config.sectionSpacing);
    }
    yield child;
  }

  Widget? get _firstVisibleChild {
    if (config.welcome != null) return config.welcome;
    if (config.quickActions.isNotEmpty) {
      return _QuickActions(items: config.quickActions);
    }
    return config.primaryContent ??
        config.secondaryContent ??
        config.activity ??
        config.notifications;
  }
}

class _QuickActions extends StatelessWidget {
  final List<Widget> items;

  const _QuickActions({required this.items});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 12,
    runSpacing: 12,
    children: items,
  );
}
