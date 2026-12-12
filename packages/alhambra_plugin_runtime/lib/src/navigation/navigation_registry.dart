import 'package:flutter/foundation.dart';
import 'package:alhambra_plugin_api/alhambra_plugin_api.dart';

import '../extensions/contribution_registry.dart';

/// Lifecycle-aware registry for plugin-provided navigation groups and items.
///
/// Listeners can rebuild shell navigation when plugins activate, deactivate,
/// or replace their contributions. Ownership is enforced at registration time
/// and all contributions are removed with their owning plugin.
class NavigationRegistry extends ContributionRegistry<NavigationContribution>
    with ChangeNotifier {
  final Map<String, NavigationGroup> _groups = {};
  final Map<String, String> _groupOwners = {};

  int _revision = 0;

  /// Monotonically increases whenever the visible navigation model changes.
  int get revision => _revision;

  void _notifyChanged() {
    _revision++;
    notifyListeners();
  }

  @override
  void register(NavigationContribution item) {
    final existing = get(item.id);
    if (existing != null && existing.ownerId != item.ownerId) {
      throw StateError(
        'Navigation contribution "${item.id}" is already owned by '
        '"${existing.ownerId}".',
      );
    }
    super.register(item);
    _notifyChanged();
  }

  @override
  void unregister(String id) {
    if (!contains(id)) return;
    super.unregister(id);
    _notifyChanged();
  }

  /// Registers a group on behalf of the activating plugin.
  ///
  /// A group ID may be replaced by its owner, but never taken over by another
  /// plugin. The owner is tracked separately to keep the public group model
  /// independent of runtime lifecycle details.
  void registerGroup(NavigationGroup group, {required String ownerId}) {
    if (ownerId.trim().isEmpty) {
      throw ArgumentError.value(ownerId, 'ownerId', 'Must not be empty.');
    }
    final existingOwner = _groupOwners[group.id];
    if (existingOwner != null && existingOwner != ownerId) {
      throw StateError(
        'Navigation group "${group.id}" is already owned by '
        '"$existingOwner".',
      );
    }
    _groups[group.id] = group;
    _groupOwners[group.id] = ownerId;
    _notifyChanged();
  }

  /// Unregisters a group only when requested by its owner.
  void unregisterGroup(String groupId, {required String ownerId}) {
    if (_groupOwners[groupId] != ownerId) return;
    _groups.remove(groupId);
    _groupOwners.remove(groupId);
    _notifyChanged();
  }

  NavigationGroup? getGroup(String groupId) => _groups[groupId];

  /// Groups in stable display order.
  List<NavigationGroup> get groups {
    final list = _groups.values.toList();
    list.sort((a, b) {
      final order = a.order.compareTo(b.order);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
    return List.unmodifiable(list);
  }

  /// Groups that have at least one item visible in [context].
  List<NavigationGroup> groupsForContext(NavigationContext context) {
    final visibleGroupIds = getAll()
        .where((item) => item.contexts.contains(context))
        .map((item) => item.groupId)
        .toSet();
    return List.unmodifiable(
      groups.where((group) => visibleGroupIds.contains(group.id)),
    );
  }

  /// Items for a group in stable contribution order, optionally filtered by
  /// the host shell surface.
  List<NavigationContribution> itemsForGroup(
    String groupId, {
    NavigationContext? context,
  }) {
    final items = getAll()
        .where(
          (item) =>
              item.groupId == groupId &&
              (context == null || item.contexts.contains(context)),
        )
        .toList();
    items.sort((a, b) {
      final order = ContributionOrdering.compare(a, b);
      return order != 0 ? order : a.id.compareTo(b.id);
    });
    return List.unmodifiable(items);
  }

  @override
  void unregisterAllForOwner(String ownerId) {
    final hadItems = getAllForOwner(ownerId).isNotEmpty;
    final groupIds = _groupOwners.entries
        .where((entry) => entry.value == ownerId)
        .map((entry) => entry.key)
        .toList(growable: false);

    super.unregisterAllForOwner(ownerId);
    for (final id in groupIds) {
      _groupOwners.remove(id);
      _groups.remove(id);
    }

    if (hadItems || groupIds.isNotEmpty) {
      _notifyChanged();
    }
  }
}
