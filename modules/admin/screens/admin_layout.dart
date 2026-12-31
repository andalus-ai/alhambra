import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../states/sidebar_provider.dart';
import '../widgets/admin_footer.dart';
import '../widgets/admin_header.dart';
import '../widgets/sidebar/admin_sidebar.dart';

class AdminScreen extends ConsumerWidget {
  final Widget? body;
  const AdminScreen({super.key, this.body});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sidebarMode = ref.watch(sidebarModeProvider);
    final isNarrow = MediaQuery.sizeOf(context).width < 600;

    return Scaffold(
      body: SafeArea(
        child: Row(
          children: [
            // Conditionarlly show sidebar based on mode
            if (!isNarrow && sidebarMode != SidebarMode.hidden)
              const AdminSidebar(),

            // Main content
            Expanded(
              child: Column(
                children: [
                  // Header
                  const AdminHeader(),

                  // Dynamic content
                  Expanded(child: body ?? const SizedBox.shrink()),
                  // Footer
                  const AdminFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
      // Drawer for mobile view
      drawer:
          isNarrow
              ? const Drawer(child: AdminSidebar(isDrawer: true))
              : null,
    );
  }
}
