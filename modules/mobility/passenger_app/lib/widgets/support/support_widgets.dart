import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../models/support_notification_settings_model.dart';

/// Expandable FAQ row.
class FaqTile extends StatelessWidget {
  final FaqItem item;
  const FaqTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          title: Text(item.question, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
          iconColor: AppColors.primary,
          collapsedIconColor: AppColors.textSecondary,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(item.answer, style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.5)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Selectable card for a support issue category.
class SupportIssueCard extends StatelessWidget {
  final SupportIssueType type;
  final bool selected;
  final VoidCallback onTap;

  const SupportIssueCard({super.key, required this.type, required this.selected, required this.onTap});

  IconData get _icon {
    switch (type) {
      case SupportIssueType.lostItem:
        return Icons.backpack_rounded;
      case SupportIssueType.refundRequest:
        return Icons.currency_exchange_rounded;
      case SupportIssueType.fareDispute:
        return Icons.receipt_long_rounded;
      case SupportIssueType.driverComplaint:
        return Icons.report_gmailerrorred_rounded;
      case SupportIssueType.technicalIssue:
        return Icons.bug_report_rounded;
      case SupportIssueType.other:
        return Icons.more_horiz_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary.withValues(alpha: 0.08) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? AppColors.primary : AppColors.surfaceMuted, width: 1.4),
        ),
        child: Column(
          children: [
            Icon(_icon, color: selected ? AppColors.primary : AppColors.textPrimary, size: 22),
            const SizedBox(height: 6),
            Text(type.label,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}
