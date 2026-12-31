import 'package:flutter/material.dart';

import '../navigation/navigation_service.dart';
import 'app_shell.dart';
import 'shell_config.dart';
import 'shell_controller.dart';

/// Named presentation profiles for the reusable Admin experience.
enum AdminVisualStyle {
  /// Balanced, responsive layout; recommended for most applications.
  defaultStyle,

  /// Familiar business-administration layout with a readable single column.
  standard,

  /// Dense operations workspace with a wider two-column content canvas.
  advanced,
}

/// Optional override for the content arrangement selected by [AdminVisualStyle].
enum AdminLayoutMode {
  /// Use the selected visual style's default content arrangement.
  adaptive,

  /// Keep every administration section in one vertical flow.
  singleColumn,

  /// Prefer a main and supporting column on wide screens; stack when narrow.
  twoColumn,
}

/// Host-composed administration surfaces.
///
/// Each slot is presentation only. Supplying a slot does not grant access to
/// the represented capability. Hosts must authorize every operation at the
/// owning service/backend and must build navigation from trusted policy.
@immutable
final class AdminShellConfig {
  /// Shared application frame: branding, trusted navigation and host actions.
  final ShellConfig shell;

  /// Selected presentation profile. Defaults to the balanced experience.
  final AdminVisualStyle style;

  /// Organization or tenant overview supplied by the host.
  final Widget? organizationOverview;

  /// User, role and access-management surface supplied by an identity module.
  final Widget? identityAccess;

  /// Installed modules and capability-management surface.
  final Widget? moduleAdministration;

  /// Audit and compliance inspection surface.
  final Widget? audit;

  /// Runtime health, jobs and operational controls.
  final Widget? operations;

  /// Optional host-defined administration landing content.
  final Widget? overview;

  /// Explicit content-layout override; [AdminLayoutMode.adaptive] uses the
  /// default associated with [style].
  final AdminLayoutMode layoutMode;

  /// Maximum width of the content region in logical pixels.
  final double maxContentWidth;

  /// Spacing between sections and columns in logical pixels.
  final double sectionSpacing;

  const AdminShellConfig({
    required this.shell,
    this.style = AdminVisualStyle.defaultStyle,
    this.organizationOverview,
    this.identityAccess,
    this.moduleAdministration,
    this.audit,
    this.operations,
    this.overview,
    this.layoutMode = AdminLayoutMode.adaptive,
    this.maxContentWidth = 1600,
    this.sectionSpacing = 24,
  }) : assert(maxContentWidth > 0),
       assert(sectionSpacing >= 0);
}

/// Reusable administration experience over the shared [AppShell].
///
/// The host composes module-owned widgets into Admin slots. Admin does not own
/// identity, authorization, audit persistence, module lifecycle or operations
/// services, and feature modules must not depend on this shell.
class AdminShell extends StatelessWidget {
  final AdminShellConfig config;
  final ShellController? controller;
  final NavigationService? navigationService;

  const AdminShell({
    super.key,
    required this.config,
    this.controller,
    this.navigationService,
  });

  @override
  Widget build(BuildContext context) {
    final navigationStyle = switch (config.style) {
      AdminVisualStyle.defaultStyle => AdaptiveNavigationStyle.adaptive,
      AdminVisualStyle.standard => AdaptiveNavigationStyle.persistent,
      AdminVisualStyle.advanced => AdaptiveNavigationStyle.dense,
    };
    final sidebarWidth = switch (config.style) {
      AdminVisualStyle.defaultStyle => null,
      AdminVisualStyle.standard => 288.0,
      AdminVisualStyle.advanced => 248.0,
    };

    return AppShell(
      config: config.shell,
      controller: controller,
      navigationService: navigationService,
      navigationStyle: navigationStyle,
      sidebarWidth: sidebarWidth,
      child: AdminContentLayout(config: config),
    );
  }
}

/// Responsive, shell-independent layout for Admin contribution slots.
class AdminContentLayout extends StatelessWidget {
  final AdminShellConfig config;

  const AdminContentLayout({super.key, required this.config});

  AdminLayoutMode get _effectiveLayoutMode {
    if (config.layoutMode != AdminLayoutMode.adaptive) {
      return config.layoutMode;
    }
    return switch (config.style) {
      AdminVisualStyle.defaultStyle => AdminLayoutMode.adaptive,
      AdminVisualStyle.standard => AdminLayoutMode.singleColumn,
      AdminVisualStyle.advanced => AdminLayoutMode.twoColumn,
    };
  }

  double get _contentMaxWidth => switch (config.style) {
    AdminVisualStyle.defaultStyle => config.maxContentWidth,
    AdminVisualStyle.standard => config.maxContentWidth.clamp(0, 1200).toDouble(),
    AdminVisualStyle.advanced => config.maxContentWidth.clamp(0, 1800).toDouble(),
  };

  EdgeInsets get _contentPadding => switch (config.style) {
    AdminVisualStyle.defaultStyle => const EdgeInsets.all(24),
    AdminVisualStyle.standard => const EdgeInsets.symmetric(
      horizontal: 32,
      vertical: 28,
    ),
    AdminVisualStyle.advanced => const EdgeInsets.all(16),
  };

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final hasSupportingContent =
            config.identityAccess != null ||
            config.operations != null ||
            config.organizationOverview != null;
        final useTwoColumns =
            _effectiveLayoutMode != AdminLayoutMode.singleColumn &&
            constraints.maxWidth >= 960 &&
            hasSupportingContent;

        final main = _mainChildren();
        final supporting = _supportingChildren();

        return SingleChildScrollView(
          padding: _contentPadding,
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: _contentMaxWidth),
              child: useTwoColumns
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: config.style == AdminVisualStyle.advanced ? 2 : 3,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _spaced(main),
                          ),
                        ),
                        SizedBox(width: config.sectionSpacing),
                        Expanded(
                          flex: config.style == AdminVisualStyle.advanced ? 1 : 2,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: _spaced(supporting),
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: _spaced([...main, ...supporting]),
                    ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _mainChildren() => [
    if (config.overview case final value?) value,
    if (config.moduleAdministration case final value?) value,
    if (config.audit case final value?) value,
  ];

  List<Widget> _supportingChildren() => [
    if (config.organizationOverview case final value?) value,
    if (config.identityAccess case final value?) value,
    if (config.operations case final value?) value,
  ];

  List<Widget> _spaced(List<Widget> children) => [
    for (var index = 0; index < children.length; index++) ...[
      if (index > 0) SizedBox(height: config.sectionSpacing),
      children[index],
    ],
  ];
}
