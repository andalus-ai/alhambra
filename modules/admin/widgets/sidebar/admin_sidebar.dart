import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../states/sidebar_provider.dart';

/// Transitional sidebar renderer for the deprecated body-only AdminScreen.
///
/// Navigation is supplied by the host using the shared alhambra_ui contracts;
/// this widget does not discover routes or inspect a global feature registry.
class AdminSidebar extends ConsumerWidget {
  final bool isDrawer;
  final String title;
  final Widget? logo;
  final List<NavigationSection> sections;
  final NavigationService? navigationService;

  const AdminSidebar({
    super.key,
    this.isDrawer = false,
    this.title = 'Administration',
    this.logo,
    this.sections = const [],
    this.navigationService,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sidebarMode = ref.watch(sidebarModeProvider);
    final isCompact = sidebarMode == SidebarMode.compact && !isDrawer;
    final theme = Theme.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: sidebarMode == SidebarMode.expanded ? 280 : 72,
      color: theme.colorScheme.surface,
      child: Column(
        children: [
          SizedBox(
            height: 64,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  logo ??
                      Icon(
                        Icons.admin_panel_settings,
                        color: theme.colorScheme.primary,
                        size: 32,
                      ),
                  if (!isCompact) ...[
                    const SizedBox(width: 12),
                    Flexible(
                      child: Text(
                        title,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Divider(height: 1, color: theme.dividerColor),
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                for (final section in sections) ...[
                  if (!isCompact)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Text(
                        section.label,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  for (final item in section.items)
                    Tooltip(
                      message: isCompact ? item.label : '',
                      child: ListTile(
                        dense: isCompact,
                        leading: Icon(item.icon ?? Icons.circle_outlined),
                        title: isCompact ? null : Text(item.label),
                        onTap: () {
                          final service = navigationService;
                          if (service != null) {
                            service.navigateTo(item);
                          } else if (item.route != null) {
                            // Compatibility fallback; new hosts should inject
                            // NavigationService instead of relying on GoRouter.
                            GoRouter.of(context).go(item.route!);
                          }
                        },
                      ),
                    ),
                ],
              ],
            ),
          ),
          Divider(height: 1, color: theme.dividerColor),
          Padding(
            padding: const EdgeInsets.all(12),
            child: isCompact
                ? const Icon(Icons.admin_panel_settings_outlined)
                : Text('Administration', style: theme.textTheme.bodySmall),
          ),
        ],
      ),
    );
  }
}
