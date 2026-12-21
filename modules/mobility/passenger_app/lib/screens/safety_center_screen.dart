import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/safety_model.dart';
import '../providers/safety_provider.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/section_header.dart';
import '../widgets/safety/safety_widgets.dart';

/// 2.12 Safety Features
/// SOS, share live trip, trusted contacts, audio recording, ride
/// verification PIN, driver identity verification, safety check-ins.
class SafetyCenterScreen extends ConsumerWidget {
  const SafetyCenterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final safety = ref.watch(safetyProvider);
    final notifier = ref.read(safetyProvider.notifier);
    final contacts = ref.watch(trustedContactsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Safety Center')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          SosButton(onPressed: () => _showSosConfirm(context)),
          const SizedBox(height: 22),
          SectionHeader(title: 'Ride verification'),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(12)),
                  child: Text(safety.verificationPin ?? '----',
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18, letterSpacing: 4)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Share this PIN with your driver to confirm you\'re getting into the right vehicle.',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(title: 'During your ride'),
          SafetyToggleTile(
            icon: Icons.share_location_rounded,
            title: 'Share live trip',
            subtitle: 'Trusted contacts can see your route in real time',
            value: safety.tripShared,
            onChanged: notifier.toggleShareTrip,
          ),
          SafetyToggleTile(
            icon: Icons.mic_rounded,
            title: 'Audio recording',
            subtitle: 'Record trip audio where legally permitted',
            value: safety.audioRecording,
            onChanged: notifier.toggleAudioRecording,
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                Icon(
                  safety.driverVerified ? Icons.verified_user_rounded : Icons.gpp_maybe_rounded,
                  color: safety.driverVerified ? AppColors.success : AppColors.warning,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    safety.driverVerified ? 'Driver identity verified' : 'Driver identity unverified',
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          SectionHeader(title: 'Trusted contacts', actionLabel: 'Add', onAction: () => _showAddContactSheet(context, ref)),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                for (final c in contacts)
                  ListTile(
                    leading: CircleAvatar(backgroundColor: AppColors.primary, child: Text(c.initials, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 12))),
                    title: Text(c.name, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                    subtitle: Text(c.phone, style: const TextStyle(fontSize: 11.5)),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger, size: 20),
                      onPressed: () => ref.read(trustedContactsProvider.notifier).removeContact(c.id),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showAddContactSheet(BuildContext context, WidgetRef ref) {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Add trusted contact', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 16),
            TextField(controller: nameController, decoration: const InputDecoration(hintText: 'Full name', prefixIcon: Icon(Icons.person_rounded))),
            const SizedBox(height: 10),
            TextField(controller: phoneController, decoration: const InputDecoration(hintText: 'Phone number', prefixIcon: Icon(Icons.phone_rounded))),
            const SizedBox(height: 16),
            AppPrimaryButton(
              label: 'Save contact',
              onPressed: nameController.text.trim().isEmpty
                  ? null
                  : () {
                      ref.read(trustedContactsProvider.notifier).addContact(nameController.text.trim(), phoneController.text.trim());
                      Navigator.of(sheetContext).pop();
                    },
            ),
          ],
        ),
      ),
    );
  }

  void _showSosConfirm(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Send emergency alert?'),
        content: const Text('This will share your live location with emergency services and your trusted contacts.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(dialogContext).pop(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () {
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Emergency alert sent to your trusted contacts')),
              );
            },
            child: const Text('Send alert'),
          ),
        ],
      ),
    );
  }
}

/// 2.13 During Ride — quick actions bottom sheet, opened from the active
/// ride monitoring screen. Kept here alongside Safety since several actions
/// (report issue, contact support) overlap with the safety domain.
Future<void> showDuringRideActionsSheet(BuildContext context, {required void Function(DuringRideAction) onSelect}) {
  return showModalBottomSheet(
    context: context,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (sheetContext) {
      return SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Trip actions', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
              const SizedBox(height: 14),
              for (final action in DuringRideAction.values)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(_iconFor(action), color: AppColors.primary),
                  title: Text(action.label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5)),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    onSelect(action);
                  },
                ),
            ],
          ),
        ),
      );
    },
  );
}

IconData _iconFor(DuringRideAction action) {
  switch (action) {
    case DuringRideAction.changeDestination:
      return Icons.edit_location_alt_rounded;
    case DuringRideAction.addStop:
      return Icons.add_location_alt_rounded;
    case DuringRideAction.splitFare:
      return Icons.call_split_rounded;
    case DuringRideAction.sendEta:
      return Icons.schedule_send_rounded;
    case DuringRideAction.reportIssue:
      return Icons.report_problem_rounded;
    case DuringRideAction.contactSupport:
      return Icons.support_agent_rounded;
    case DuringRideAction.liveFare:
      return Icons.receipt_long_rounded;
  }
}
