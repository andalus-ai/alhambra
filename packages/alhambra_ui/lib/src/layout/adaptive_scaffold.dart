import 'package:flutter/material.dart';
import '../navigation/navigation_item.dart';
import '../navigation/navigation_section.dart';
import '../theme/dimensions.dart';
import 'responsive_layout.dart';

/// An adaptive application scaffold that renders:
/// - A bottom navigation bar on compact screens
/// - A navigation rail on medium screens
/// - A grouped persistent side navigation drawer on expanded screens.
class AdaptiveScaffold extends StatelessWidget {
  final List<NavigationItem> items;
  final List<NavigationSection> sections;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final PreferredSizeWidget? appBar;
  final Widget body;
  final Widget? floatingActionButton;

  const AdaptiveScaffold({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    this.sections = const [],
    this.appBar,
    this.floatingActionButton,
  });

  int get _safeSelectedIndex =>
      items.isEmpty ? 0 : selectedIndex.clamp(0, items.length - 1).toInt();

  List<Widget> _buildGroupedDestinations(BuildContext context) {
    if (sections.isEmpty) {
      return items.asMap().entries.map((entry) {
        final index = entry.key;
        final item = entry.value;
        return _buildDestination(item, index);
      }).toList();
    }

    var index = 0;
    final children = <Widget>[];
    for (final section in sections) {
      final visibleItems = section.items;
      if (visibleItems.isEmpty) continue;
      children.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            section.label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ),
      );
      for (final item in visibleItems) {
        children.add(_buildDestination(item, index));
        index++;
      }
    }
    return children;
  }

  Widget _buildDestination(NavigationItem item, int index) {
    return ListTile(
      leading: Icon(item.icon ?? Icons.circle_outlined),
      title: Text(item.label),
      selected: index == _safeSelectedIndex,
      onTap: () => onDestinationSelected(index),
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
                    destinations: items
                        .map(
                          (item) => NavigationDestination(
                            icon: Icon(item.icon ?? Icons.circle_outlined),
                            selectedIcon:
                                Icon(item.selectedIcon ?? item.icon ?? Icons.circle),
                            label: item.label,
                          ),
                        )
                        .toList(),
                  ),
          );
        }

        if (screenSize.isMedium) {
          return Scaffold(
            appBar: appBar,
            floatingActionButton: floatingActionButton,
            body: Row(
              children: [
                if (items.isNotEmpty)
                  NavigationRail(
                    selectedIndex: _safeSelectedIndex,
                    onDestinationSelected: onDestinationSelected,
                    labelType: NavigationRailLabelType.selected,
                    destinations: items
                        .map(
                          (item) => NavigationRailDestination(
                            icon: Icon(item.icon ?? Icons.circle_outlined),
                            selectedIcon:
                                Icon(item.selectedIcon ?? item.icon ?? Icons.circle),
                            label: Text(item.label),
                          ),
                        )
                        .toList(),
                  ),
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
              if (items.isNotEmpty)
                SizedBox(
                  width: AlhambraDimensions.navSidebarWidth,
                  child: Drawer(
                    elevation: 0,
                    child: ListView(
                      padding: EdgeInsets.zero,
                      children: [
                        DrawerHeader(
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme.surfaceContainerHighest,
                          ),
                          child: Text(
                            'Alhambra',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        ..._buildGroupedDestinations(context),
                      ],
                    ),
                  ),
                ),
              if (items.isNotEmpty) const VerticalDivider(thickness: 1, width: 1),
              Expanded(child: body),
            ],
          ),
        );
      },
    );
  }
}
