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
/// The legacy [body]-only form remains available temporarily for migration;
/// it continues to use the old app-coupled header/sidebar/footer composition.
class AdminScreen extends ConsumerWidget {
  /// Host-owned AdminShell composition, including branding and trusted nav.
  final AdminShellConfig? config;

  /// Optional externally-owned selection controller.
  final ShellController? shellController;

  /// Optional host router/navigation adapter.
  final NavigationService? navigationService;

  /// Legacy content-only API. Prefer [config] for all new integrations.
  @Deprecated('Provide AdminShellConfig through config instead.')
  final Widget? body;

  const AdminScreen({
    super.key,
    this.config,
    this.shellController,
    this.navigationService,
    @Deprecated('Provide AdminShellConfig through config instead.')
    this.body,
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

  /// Kept as a migration bridge until all old AdminScreen callers are moved.
  Widget _buildLegacyLayout(BuildContext context, WidgetRef ref) {
    final sidebarMode = ref.watch(sidebarModeProvider);
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            if (!isNarrow && sidebarMode != SidebarMode.hidden)
              const AdminSidebar(),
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
          ? const Drawer(child: AdminSidebar(isDrawer: true))
          : null,
    );
  }
}
