import 'dart:async';
import 'package:flutter/widgets.dart';
import '../extensions/contribution_ordering.dart';
import 'navigation_context.dart';

/// A plugin-owned entry in a host-composed navigation surface.
class NavigationContribution implements OrderedContribution {
  @override
  final String id;

  @override
  final String ownerId;

  final String groupId;
  final String label;
  final IconData? icon;
  final String? viewId;

  /// Optional plugin-owned command executed when this destination is selected.
  /// The runtime host verifies command ownership before dispatch.
  final String? commandId;

  /// Shell surfaces on which this entry may be presented.
  ///
  /// This is a visibility hint only; authorization must be enforced by the
  /// destination and its owning services.
  final Set<NavigationContext> contexts;

  @override
  final int order;

  final FutureOr<void> Function(BuildContext context)? action;

  const NavigationContribution({
    required this.id,
    required this.ownerId,
    required this.groupId,
    required this.label,
    this.icon,
    this.viewId,
    this.commandId,
    this.contexts = const {
      NavigationContext.home,
      NavigationContext.admin,
      NavigationContext.workspace,
    },
    this.order = 0,
    this.action,
  }) : assert(
         commandId == null || action == null,
         'A navigation contribution cannot define both commandId and action.',
       );
}
