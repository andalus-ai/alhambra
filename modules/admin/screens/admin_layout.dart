import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../states/sidebar_provider.dart';
import '../widgets/admin_footer.dart';
import '../widgets/admin_header.dart';
import '../widgets/sidebar/admin_sidebar.dart';

/// Administration host entry point.
///
/// New hosts should provide [config] and use the canonical shared AdminShell.
/// The legacy [body]-only form remains available temporarily and accepts
/// explicit host navigation contributions while consumers migrate.
class AdminScreen extends ConsumerWidget {
  final AdminShellConfig? config;
  final ShellController? shellController;
  final NavigationService? navigationService;

  /// Navigation supplied by the host for the deprecated body-only layout.
  @Deprecated('Provide AdminShellConfig through config instead.')
  final List<NavigationSection> legacyNavigationSections;

  @Deprecated('Provide AdminShellConfig through config instead.')
  final Widget? body;

  const AdminScreen({
    super.key,
    this.config,
    this.shellController,
    this.navigationService,
    this.legacyNavigationSections = const [],
    @Deprecated('Provide AdminShellConfig through config instead.') this.body,
  }) : assert(
         config == null || body == null,
         'Use AdminShellConfig slots instead of combining config and body.',
       );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shellConfig = config;
    if (shellConfig != null) {
      return AdminShell(
        config: shellConfig,
        controller: shellController,
        navigationService: navigationService,
      );
    }
    return _buildLegacyLayout(context, ref);
  }

  Widget _buildLegacyLayout(BuildContext context, WidgetRef ref) {
    final sidebarMode = ref.watch(sidebarModeProvider);
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (!isNarrow && sidebarMode != SidebarMode.hidden)
              AdminSidebar(
                sections: legacyNavigationSections,
                navigationService: navigationService,
              ),
            Expanded(
              child: Column(
                children: [
                  const AdminHeader(),
                  Expanded(child: body ?? const SizedBox.shrink()),
                  const AdminFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
      drawer: isNarrow
          ? Drawer(
              child: AdminSidebar(
                isDrawer: true,
                sections: legacyNavigationSections,
                navigationService: navigationService,
              ),
            )
          : null,
    );
  }
}
