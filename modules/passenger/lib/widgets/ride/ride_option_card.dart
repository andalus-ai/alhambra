import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_colors.dart';
import '../../models/ride_option_model.dart';
import '../common/status_pill.dart';

final _currencyFmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

/// Selectable card for a single ride tier. Reused in the ride discovery
/// list and could also back a compact horizontal picker elsewhere.
class RideOptionCard extends StatelessWidget {
  final RideOptionModel option;
  final bool selected;
  final VoidCallback onTap;

  const RideOptionCard({super.key, required this.option, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.08) : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? AppColors.primary : AppColors.surfaceMuted, width: 1.6),
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: selected ? AppColors.primary : AppColors.surfaceMuted,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(option.icon, color: selected ? Colors.white : AppColors.textPrimary, size: 26),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(option.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                      const SizedBox(width: 6),
                      if (option.isEcoFriendly)
                        const StatusPill(label: 'Eco', color: AppColors.success, icon: Icons.eco_rounded),
                      if (option.isAccessible) ...[
                        const SizedBox(width: 4),
                        const StatusPill(label: 'Accessible', color: AppColors.primary, icon: Icons.accessible_rounded),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${option.description} · ${option.capacity} seats',
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.schedule_rounded, size: 13, color: AppColors.textSecondary),
                      const SizedBox(width: 3),
                      Text('${option.etaMinutes} min away',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  _currencyFmt.format(option.estimatedFare),
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
                ),
                if (option.surgeMultiplier > 1.0)
                  Text('${option.surgeMultiplier.toStringAsFixed(2)}x surge',
                      style: const TextStyle(color: AppColors.tertiary, fontSize: 11, fontWeight: FontWeight.w700)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
