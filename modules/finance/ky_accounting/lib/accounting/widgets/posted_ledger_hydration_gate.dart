import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../states/accounting_core_provider.dart';

/// Prevents ledger projections from being presented before persisted postings
/// have been hydrated successfully.
class PostedLedgerHydrationGate extends ConsumerWidget {
  const PostedLedgerHydrationGate({
    super.key,
    required this.child,
    this.loadingMessage = 'Loading posted ledger…',
  });

  final Widget child;
  final String loadingMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(postedLedgerHydrationStatusProvider);

    return status.when(
      loading: () => _LedgerHydrationMessage(
        icon: Icons.sync_rounded,
        title: loadingMessage,
        message: 'Financial totals will appear after the ledger is loaded.',
        showProgress: true,
      ),
      error: (_, __) => _LedgerHydrationMessage(
        icon: Icons.warning_amber_rounded,
        title: 'Posted ledger unavailable',
        message:
            'Saved ledger data could not be loaded safely. No balances or '
            'statement totals are shown. Check storage and retry.',
        onRetry: () => ref.invalidate(postedLedgerProvider),
      ),
      data: (_) => child,
    );
  }
}

class _LedgerHydrationMessage extends StatelessWidget {
  const _LedgerHydrationMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.showProgress = false,
    this.onRetry,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool showProgress;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (showProgress)
                const CircularProgressIndicator()
              else
                Icon(icon, size: 36, color: theme.colorScheme.error),
              const SizedBox(height: 16),
              Text(title, style: theme.textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(message, textAlign: TextAlign.center),
              if (onRetry != null) ...[
                const SizedBox(height: 16),
                FilledButton.icon(
                  onPressed: onRetry,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Retry'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
