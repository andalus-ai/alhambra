import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../providers/settings_provider.dart';
import '../../providers/sync_queue_provider.dart';

/// Slim banner that appears app-wide when connectivity drops, and shows a
/// pending-sync count once it returns (2.22 Offline & Connectivity).
/// Wrap any screen's body with [OfflineAwareScaffoldBody] to get this for
/// free, or drop [ConnectivityBanner] directly into a custom layout.
class ConnectivityBanner extends ConsumerWidget {
  const ConnectivityBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOnline = ref.watch(isOnlineProvider);
    final pendingSync = ref.watch(pendingSyncCountProvider);

    if (isOnline && pendingSync == 0) return const SizedBox.shrink();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      color: isOnline ? AppColors.success : AppColors.warning,
      child: Row(
        children: [
          Icon(
            isOnline ? Icons.sync_rounded : Icons.wifi_off_rounded,
            color: Colors.white,
            size: 15,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isOnline
                  ? 'Back online — syncing $pendingSync pending update${pendingSync == 1 ? '' : 's'}…'
                  : "You're offline. Cached maps & receipts are still available.",
              style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// Convenience wrapper: puts the [ConnectivityBanner] above arbitrary screen
/// content without every screen needing to know about connectivity state.
class OfflineAwareScaffoldBody extends StatelessWidget {
  final Widget child;
  const OfflineAwareScaffoldBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const ConnectivityBanner(),
        Expanded(child: child),
      ],
    );
  }
}
