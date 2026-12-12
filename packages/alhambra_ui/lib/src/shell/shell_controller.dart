import 'package:flutter/foundation.dart';
import 'shell_state.dart';
import '../navigation/navigation_item.dart';

/// State controller for the shell, providing observable mutations.
class ShellController extends ChangeNotifier {
  ShellState _state;

  ShellController([ShellState initialState = const ShellState()]) : _state = initialState;

  ShellState get state => _state;

  void selectIndex(int index) {
    if (_state.selectedIndex == index) return;
    _state = _state.copyWith(selectedIndex: index);
    notifyListeners();
  }

  /// Selects a destination by its stable ID as well as its current visual index.
  void selectDestination(NavigationItem item, int index) {
    if (_state.selectedIndex == index &&
        _state.selectedNavigationId == item.id) {
      return;
    }
    _state = _state.copyWith(
      selectedIndex: index,
      selectedNavigationId: item.id,
    );
    notifyListeners();
  }

  /// Reconciles selection after plugin contributions are added, removed or
  /// reordered. A removed destination falls back to the first available item.
  void reconcileDestinations(List<NavigationItem> items) {
    final currentId = _state.selectedNavigationId;
    final currentIndex = currentId == null
        ? -1
        : items.indexWhere((item) => item.id == currentId);
    final nextIndex = currentId != null
        ? currentIndex >= 0
            ? currentIndex
            : 0
        : items.isEmpty
            ? 0
            : _state.selectedIndex.clamp(0, items.length - 1).toInt();
    final nextId = items.isEmpty ? null : items[nextIndex].id;

    if (_state.selectedIndex == nextIndex &&
        _state.selectedNavigationId == nextId) {
      return;
    }
    _state = _state.copyWith(
      selectedIndex: nextIndex,
      selectedNavigationId: nextId,
      clearSelectedNavigationId: nextId == null,
    );
    notifyListeners();
  }

  void toggleSidebar() {
    _state = _state.copyWith(isSidebarExpanded: !_state.isSidebarExpanded);
    notifyListeners();
  }

  void toggleSearch([bool? open]) {
    _state = _state.copyWith(isSearchOpen: open ?? !_state.isSearchOpen);
    notifyListeners();
  }
}
