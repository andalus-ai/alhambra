import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../states/dashboard_provider.dart';
import '../states/provider.dart';
import '../states/sidebar_provider.dart';

/// Transitional header for legacy AdminScreen consumers.
///
/// New integrations should configure header actions through ShellConfig.
/// This widget accepts host-owned account presentation instead of loading an
/// application-specific user or authentication provider.
class AdminHeader extends ConsumerWidget {
  final String? title;
  final Widget? accountMenu;
  final List<Widget> actions;

  const AdminHeader({
    super.key,
    this.title,
    this.accountMenu,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentPage = ref.watch(currentPageProvider);
    final sidebarMode = ref.watch(sidebarModeProvider);
    final themeMode = ref.watch(themeModeProvider);

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (MediaQuery.of(context).size.width < 600)
            IconButton(
              icon: const Icon(Icons.menu),
              onPressed: () => Scaffold.of(context).openDrawer(),
            ),
          if (MediaQuery.of(context).size.width >= 600)
            IconButton(
              icon: Icon(
                sidebarMode == SidebarMode.expanded
                    ? Icons.menu_open
                    : Icons.menu,
              ),
              onPressed: () {
                ref.read(sidebarModeProvider.notifier).state =
                    switch (sidebarMode) {
                      SidebarMode.expanded => SidebarMode.compact,
                      SidebarMode.compact => SidebarMode.hidden,
                      SidebarMode.hidden => SidebarMode.expanded,
                    };
              },
            ),
          Expanded(
            child: Text(
              title ?? currentPage,
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          IconButton(icon: const Icon(Icons.search), onPressed: () {}),
          Badge(
            label: const Text('3'),
            child: IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () {},
            ),
          ),
          IconButton(
            icon: Icon(
              themeMode == ThemeMode.dark
                  ? Icons.wb_sunny_outlined
                  : Icons.nightlight_round,
            ),
            onPressed: () {
              ref.read(themeModeProvider.notifier).state =
                  themeMode == ThemeMode.dark
                      ? ThemeMode.light
                      : ThemeMode.dark;
            },
          ),
          ...actions,
          if (accountMenu != null) ...[
            const SizedBox(width: 8),
            accountMenu!,
          ],
        ],
      ),
    );
  }
}
