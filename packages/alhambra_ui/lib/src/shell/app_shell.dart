import 'package:flutter/material.dart';
import '../layout/adaptive_scaffold.dart';
import '../navigation/navigation_item.dart';
import '../navigation/navigation_service.dart';
import 'shell_config.dart';
import 'shell_controller.dart';

/// The top-level application shell widget. Provides standard responsive navigation,
/// top bar, action surface, and content projection.
class AppShell extends StatefulWidget {
  final ShellConfig config;
  final ShellController? controller;
  final NavigationService? navigationService;
  final Widget child;
  final AdaptiveNavigationStyle navigationStyle;
  final double? sidebarWidth;

  const AppShell({
    super.key,
    required this.config,
    required this.child,
    this.controller,
    this.navigationService,
    this.navigationStyle = AdaptiveNavigationStyle.adaptive,
    this.sidebarWidth,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late final ShellController _controller;
  late final bool _ownsController;
  late List<String> _knownDestinationIds;

  @override
  void initState() {
    super.initState();
    _ownsController = widget.controller == null;
    _controller = widget.controller ?? ShellController();
    _controller.addListener(_onControllerUpdate);
    _knownDestinationIds = _flattenedItems.map((item) => item.id).toList();
    _controller.reconcileDestinations(_flattenedItems);
  }

  @override
  void didUpdateWidget(covariant AppShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextIds = _flattenedItems.map((item) => item.id).toList();
    if (!_sameIds(_knownDestinationIds, nextIds)) {
      _knownDestinationIds = nextIds;
      _controller.reconcileDestinations(_flattenedItems);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onControllerUpdate);
    if (_ownsController) _controller.dispose();
    super.dispose();
  }

  void _onControllerUpdate() {
    if (mounted) setState(() {});
  }

  List<NavigationItem> get _flattenedItems =>
      widget.config.navigationSections.expand((section) => section.items).toList();

  bool _sameIds(List<String> left, List<String> right) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index] != right[index]) return false;
    }
    return true;
  }

  void _onDestinationSelected(int index) {
    final items = _flattenedItems;
    if (index < 0 || index >= items.length) return;
    final item = items[index];
    _controller.selectDestination(item, index);
    widget.navigationService?.navigateTo(item);
  }

  @override
  Widget build(BuildContext context) {
    final items = _flattenedItems;
    final selectedId = _controller.state.selectedNavigationId;
    final selectedById = selectedId == null
        ? -1
        : items.indexWhere((item) => item.id == selectedId);
    final selectedIndex = selectedById >= 0
        ? selectedById
        : items.isEmpty
            ? 0
            : _controller.state.selectedIndex.clamp(0, items.length - 1).toInt();

    return AdaptiveScaffold(
      items: items,
      sections: widget.config.navigationSections,
      selectedIndex: selectedIndex,
      onDestinationSelected: _onDestinationSelected,
      navigationStyle: widget.navigationStyle,
      sidebarWidth: widget.sidebarWidth,
      sidebarHeader: SizedBox(
        height: 64,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              if (widget.config.logo != null) ...[
                widget.config.logo!,
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(
                  widget.config.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        title: Row(
          children: [
            if (widget.config.logo != null) ...[
              widget.config.logo!,
              const SizedBox(width: 8),
            ],
            Text(widget.config.title),
          ],
        ),
        actions: [
          ...widget.config.actions,
          if (widget.config.statusWidget != null) widget.config.statusWidget!,
        ],
      ),
      body: widget.child,
    );
  }
}
