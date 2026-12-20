import 'package:alhambra_ui/alhambra_ui.dart';
import 'package:flutter/material.dart';

import '../models/kitchen_ticket_action.dart';

/// Displays the latest ticket action outcome with optional undo and dismiss.
class KitchenTicketActionFeedbackBanner extends StatelessWidget {
  const KitchenTicketActionFeedbackBanner({
    super.key,
    required this.result,
    this.onUndo,
    this.onDismissed,
  });

  final KitchenTicketActionResult result;
  final VoidCallback? onUndo;
  final VoidCallback? onDismissed;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final tone = result.applied ? colors.primary : colors.error;
    final actions = onUndo == null && onDismissed == null
        ? null
        : _TicketFeedbackActions(onUndo: onUndo, onDismissed: onDismissed);

    return AHInlineNotice(
      leading: Icon(_feedbackIcon(result.outcome), color: tone, size: 20),
      message: result.message,
      backgroundColor: tone.withValues(alpha: .08),
      borderColor: tone.withValues(alpha: .22),
      foregroundColor: colors.onSurface,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      messageMaxLines: 2,
      messageStyle: theme.textTheme.bodySmall?.copyWith(
        color: colors.onSurface,
        fontWeight: FontWeight.w800,
      ),
      semanticsLabel: result.message,
      liveRegion: true,
      trailing: actions,
    );
  }
}

/// Keeps ticket-specific undo and dismiss actions outside the shared surface.
class _TicketFeedbackActions extends StatelessWidget {
  const _TicketFeedbackActions({this.onUndo, this.onDismissed});

  final VoidCallback? onUndo;
  final VoidCallback? onDismissed;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onUndo != null)
          IconButton(
            tooltip: 'Undo last ticket action',
            onPressed: onUndo,
            icon: const Icon(Icons.undo_rounded),
          ),
        if (onDismissed != null)
          IconButton(
            tooltip: 'Dismiss ticket action feedback',
            onPressed: onDismissed,
            icon: const Icon(Icons.close_rounded),
          ),
      ],
    );
  }
}

IconData _feedbackIcon(KitchenTicketActionOutcome outcome) {
  return switch (outcome) {
    KitchenTicketActionOutcome.applied => Icons.check_circle_outline_rounded,
    KitchenTicketActionOutcome.noSelectedTicket ||
    KitchenTicketActionOutcome.ticketNotFound ||
    KitchenTicketActionOutcome.unavailable => Icons.info_outline_rounded,
  };
}
