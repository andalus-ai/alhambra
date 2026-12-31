import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/features/features_registry.dart';
import '../../states/sidebar_provider.dart';
import 'sidebar_menu.dart';

/// Legacy feature-registry navigation retained for existing app consumers.
///
/// New hosts must supply trusted NavigationSection contributions through the
/// canonical shared AdminShell instead.
class AdminSidebar extends ConsumerWidget {
  final bool isDrawer;
  final String title;
  final Widget? logo;

  const AdminSidebar({
    super.key,
    this.isDrawer = false,
    this.title = 'Administration',
    this.logo,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sidebarMode = ref.watch(sidebarModeProvider);
    final isCompact = sidebarMode == SidebarMode.compact && !isDrawer;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      width: SidebarMode.expanded == sidebarMode ? 280 : 72,
      color: Theme.of(context).colorScheme.surface,
      child: Column(
        children: [
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 1,
                ),
              ),
            ),
            child: Row(
              children: [
                logo ??
                    Icon(
                      Icons.admin_panel_settings,
                      color: Theme.of(context).colorScheme.primary,
                      size: 32,
                    ),
                if (!isCompact) ...[
                  const SizedBox(width: 12),
                  Flexible(
                    child: Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Theme.of(context).colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: SidebarMenuWidget(
              displayMode: sidebarMode,
              menuItems: FeaturesRegistry.getFeatures(),
              onMenuSelected: (menu) {
                final path = menu.path;
                if (path != null) context.go(path);
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Theme.of(context).dividerColor,
                  width: 1,
                ),
              ),
            ),
            child: isCompact
                ? IconButton(
                    icon: const Icon(Icons.help_outline),
                    onPressed: () {},
                  )
                : Row(
                    children: [
                      Text(
                        'Administration',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const Spacer(),
                      TextButton.icon(
                        icon: const Icon(Icons.help_outline, size: 16),
                        label: const Text('Help'),
                        onPressed: () {},
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
