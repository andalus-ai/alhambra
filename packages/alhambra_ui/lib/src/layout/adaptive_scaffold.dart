import 'package:flutter/material.dart';
import '../navigation/navigation_item.dart';
import '../navigation/navigation_section.dart';
import '../theme/dimensions.dart';
import 'responsive_layout.dart';

/// Navigation presentation used by [AdaptiveScaffold].
enum AdaptiveNavigationStyle {
  /// Bottom navigation on compact, rail on medium and sidebar on wide screens.
  adaptive,

  /// Keep navigation visibly expanded on medium and wide screens.
  persistent,

  /// Compact, information-dense navigation for operational workspaces.
  dense,
}

/// An adaptive application scaffold that renders the shared navigation model
/// using one of the supported presentation styles.
class AdaptiveScaffold extends StatelessWidget {
  final List<NavigationItem> items;
  final List<NavigationSection> sections;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;
  final AdaptiveNavigationStyle navigationStyle;
  final double? sidebarWidth;
  final Widget? sidebarHeader;

  const AdaptiveScaffold({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.sections = const [],
    this.appBar,
    this.floatingActionButton,
    this.navigationStyle = AdaptiveNavigationStyle.adaptive,
    this.sidebarWidth,
    this.sidebarHeader,
  }) : assert(sidebarWidth == null || sidebarWidth > 0);

  int get _safeSelectedIndex =>
      items.isEmpty ? 0 : selectedIndex.clamp(0, items.length - 1).toInt();

  bool get _persistent => navigationStyle != AdaptiveNavigationStyle.adaptive;
  bool get _dense => navigationStyle == AdaptiveNavigationStyle.dense;

  List<Widget> _buildGroupedDestinations(BuildContext context) {
    if (sections.isEmpty) {
      return items.asMap().entries.map((entry) {
        return _buildDestination(entry.value, entry.key);
      }).toList();
    }

    var index = 0;
    final children = <Widget>[];
    for (final section in sections) {
      if (section.items.isEmpty) continue;
      children.add(
        Padding(
          padding: EdgeInsets.fromLTRB(16, _dense ? 12 : 16, 16, 8),
          child: Text(
            section.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
      for (final item in section.items) {
        children.add(_buildDestination(item, index));
        index++;
      }
    }
    return children;
  }

  Widget _buildDestination(NavigationItem item, int index) {
    return ListTile(
      dense: _dense,
      visualDensity: _dense ? VisualDensity.compact : VisualDensity.standard,
      leading: Icon(item.icon ?? Icons.circle_outlined),
      title: Text(item.label, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: item.badge == null
          ? null
          : _NavigationBadge(label: item.badge!),
      selected: index == _safeSelectedIndex,
      onTap: () => onDestinationSelected(index),
    );
  }

  Widget _buildSidebar(BuildContext context) {
    return SizedBox(
      key: const Key('adaptive-navigation-sidebar'),
      width: sidebarWidth ?? AlhambraDimensions.navSidebarWidth,
      child: Material(
        color: Theme.of(context).colorScheme.surface,
        child: Column(
          children: [
            if (sidebarHeader != null)
              sidebarHeader!
            else
              DrawerHeader(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Alhambra',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: _buildGroupedDestinations(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ResponsiveLayout(
      builder: (context, screenSize) {
        if (screenSize.isCompact) {
          return Scaffold(
            appBar: appBar,
            body: body,
            floatingActionButton: floatingActionButton,
            bottomNavigationBar: items.isEmpty
                ? null
                : NavigationBar(
                    selectedIndex: _safeSelectedIndex,
                    onDestinationSelected: onDestinationSelected,
                    destinations: items.map((item) => NavigationDestination(
                      icon: Icon(item.icon ?? Icons.circle_outlined),
                      selectedIcon: Icon(item.selectedIcon ?? item.icon ?? Icons.circle),
                      label: item.label,
                    )).toList(),
                  ),
          );
        }

        if (screenSize.isMedium && !_persistent) {
          return Scaffold(
            appBar: appBar,
            floatingActionButton: floatingActionButton,
            body: Row(
              children: [
                if (items.isNotEmpty)
                  NavigationRail(
                    selectedIndex: _safeSelectedIndex,
                    onDestinationSelected: onDestinationSelected,
                    extended: false,
                    labelType: NavigationRailLabelType.selected,
                    destinations: items.map((item) => NavigationRailDestination(
                      icon: Icon(item.icon ?? Icons.circle_outlined),
                      selectedIcon: Icon(item.selectedIcon ?? item.icon ?? Icons.circle),
                      label: Text(item.label),
                    )).toList(),
                  ),
                if (items.isNotEmpty) const VerticalDivider(thickness: 1, width: 1),
                Expanded(child: body),
              ],
            ),
          );
        }

        if (screenSize.isMedium && _persistent) {
          return Scaffold(
            appBar: appBar,
            floatingActionButton: floatingActionButton,
            body: Row(
              children: [
                if (items.isNotEmpty) _buildSidebar(context),
                if (items.isNotEmpty) const VerticalDivider(thickness: 1, width: 1),
                Expanded(child: body),
              ],
            ),
          );
        }

        return Scaffold(
          appBar: appBar,
          floatingActionButton: floatingActionButton,
          body: Row(
            children: [
              if (items.isNotEmpty) _buildSidebar(context),
              if (items.isNotEmpty) const VerticalDivider(thickness: 1, width: 1),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }
}

class _NavigationBadge extends StatelessWidget {
  final String label;

  const _NavigationBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall,
      ),
    );
  }
}
