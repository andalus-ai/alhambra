/// State for the overall application shell.
final class ShellState {
  final int selectedIndex;
  /// Stable destination identity, retained when plugin contributions reorder.
  final String? selectedNavigationId;
  final bool isSidebarExpanded;
  final bool isSearchOpen;
  final Map<String, Object?> customState;

  const ShellState({
    this.selectedIndex = 0,
    this.selectedNavigationId,
    this.isSidebarExpanded = true,
    this.isSearchOpen = false,
    this.customState = const {},
  });

  ShellState copyWith({
    int? selectedIndex,
    String? selectedNavigationId,
    bool clearSelectedNavigationId = false,
    bool? isSidebarExpanded,
    bool? isSearchOpen,
    Map<String, Object?>? customState,
  }) {
    return ShellState(
      selectedIndex: selectedIndex ?? this.selectedIndex,
      selectedNavigationId: clearSelectedNavigationId
          ? null
          : selectedNavigationId ?? this.selectedNavigationId,
      isSidebarExpanded: isSidebarExpanded ?? this.isSidebarExpanded,
      isSearchOpen: isSearchOpen ?? this.isSearchOpen,
      customState: customState ?? this.customState,
    );
  }

  @override
  String toString() =>
      'ShellState(index: $selectedIndex, destination: $selectedNavigationId, sidebar: $isSidebarExpanded)';
}
