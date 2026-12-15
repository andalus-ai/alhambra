import 'package:flutter/material.dart';

import '../models/kitchen_ticket_transition.dart';
import '../models/kitchen_ticket_action.dart';

/// Displays append-only operator audit records from the durable ticket store.
class KitchenTicketAuditHistoryPanel extends StatelessWidget {
  const KitchenTicketAuditHistoryPanel({
    super.key,
    required this.ticketId,
    required this.records,
    this.loading = false,
    this.error,
    this.onRefresh,
  });

  final String ticketId;
  final List<KitchenTicketActionAuditRecord> records;
  final bool loading;
  final Object? error;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.history),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ticket action history · $ticketId',
                    style: theme.textTheme.titleSmall,
                  ),
                ),
                if (loading)
                  const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else if (onRefresh != null)
                  IconButton(
                    tooltip: 'Refresh action history',
                    onPressed: onRefresh,
                    icon: const Icon(Icons.refresh),
                  ),
              ],
            ),
            if (error != null)
              Text(
                'Action history could not be loaded: $error',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.error),
              ),
            if (records.isEmpty && !loading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'No persisted actions for this ticket yet.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              )
            else
              for (final record in records)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.check_circle_outline),
                  title: Text(
                    '${record.action.label}: ${record.fromStage.name} → ${record.toStage.name}',
                  ),
                  subtitle: Text(
                    '${record.operator.displayName} · ${record.operator.roleLabel ?? 'Operator'} · ${record.occurredAt.toLocal()}',
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
