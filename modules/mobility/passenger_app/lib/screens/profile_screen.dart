import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/profile_model.dart';
import '../providers/profile_provider.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/section_header.dart';
import '../widgets/profile/profile_widgets.dart';

/// 2.2 Passenger Profile
/// Name, photo, phone/email, DOB, gender, emergency contact, accessibility
/// requirements, ride preferences.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(profileProvider);
    final notifier = ref.read(profileProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('My Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          Center(
            child: ProfileAvatar(
              initials: profile.initials,
              onEdit: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Photo picker would open here'))),
            ),
          ),
          const SizedBox(height: 10),
          Center(child: Text(profile.fullName, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18))),
          const SizedBox(height: 22),
          SectionHeader(title: 'Personal information'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                ProfileFieldTile(
                  icon: Icons.badge_rounded,
                  label: 'Full name',
                  value: profile.fullName,
                  onTap: () => _editTextField(context, 'Full name', profile.fullName, (v) => notifier.updateBasicInfo(fullName: v)),
                ),
                const Divider(height: 1),
                ProfileFieldTile(
                  icon: Icons.phone_rounded,
                  label: 'Phone number',
                  value: profile.phone,
                  onTap: () => _editTextField(context, 'Phone number', profile.phone, (v) => notifier.updateBasicInfo(phone: v)),
                ),
                const Divider(height: 1),
                ProfileFieldTile(
                  icon: Icons.email_rounded,
                  label: 'Email address',
                  value: profile.email,
                  onTap: () => _editTextField(context, 'Email address', profile.email, (v) => notifier.updateBasicInfo(email: v)),
                ),
                const Divider(height: 1),
                ProfileFieldTile(
                  icon: Icons.cake_rounded,
                  label: 'Date of birth',
                  value: profile.dateOfBirth != null
                      ? '${profile.dateOfBirth!.day}/${profile.dateOfBirth!.month}/${profile.dateOfBirth!.year}'
                      : 'Not set (optional)',
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      firstDate: DateTime(1940),
                      lastDate: DateTime.now(),
                      initialDate: profile.dateOfBirth ?? DateTime(2000, 1, 1),
                    );
                    if (picked != null) notifier.setDateOfBirth(picked);
                  },
                ),
                const Divider(height: 1),
                ProfileFieldTile(
                  icon: Icons.wc_rounded,
                  label: 'Gender',
                  value: profile.gender?.label ?? 'Not set (optional)',
                  onTap: () => _showGenderPicker(context, ref),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Emergency contact'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                ProfileFieldTile(
                  icon: Icons.contact_emergency_rounded,
                  label: 'Contact name',
                  value: profile.emergencyContactName ?? 'Not set',
                  onTap: () => _editTextField(
                    context,
                    'Emergency contact name',
                    profile.emergencyContactName ?? '',
                    (v) => notifier.setEmergencyContact(v, profile.emergencyContactPhone ?? ''),
                  ),
                ),
                const Divider(height: 1),
                ProfileFieldTile(
                  icon: Icons.phone_in_talk_rounded,
                  label: 'Contact phone',
                  value: profile.emergencyContactPhone ?? 'Not set',
                  onTap: () => _editTextField(
                    context,
                    'Emergency contact phone',
                    profile.emergencyContactPhone ?? '',
                    (v) => notifier.setEmergencyContact(profile.emergencyContactName ?? '', v),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Accessibility requirements'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: accessibilityOptions.map((option) {
              final selected = profile.accessibilityRequirements.contains(option);
              return FilterChip(
                label: Text(option, style: const TextStyle(fontSize: 12)),
                selected: selected,
                onSelected: (_) => notifier.toggleAccessibilityRequirement(option),
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textPrimary, fontWeight: FontWeight.w600),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Ride preferences'),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
            child: Column(
              children: [
                _prefSwitch(
                  'Quiet ride',
                  'Minimal conversation with driver',
                  profile.ridePreferences.quietRide,
                  (v) => notifier.updateRidePreferences(profile.ridePreferences.copyWith(quietRide: v)),
                ),
                const Divider(height: 1),
                _prefSwitch(
                  'Pet friendly',
                  'I may travel with a pet',
                  profile.ridePreferences.petFriendly,
                  (v) => notifier.updateRidePreferences(profile.ridePreferences.copyWith(petFriendly: v)),
                ),
                const Divider(height: 1),
                _prefSwitch(
                  'Extra luggage space',
                  'I usually travel with bags',
                  profile.ridePreferences.extraLuggageSpace,
                  (v) => notifier.updateRidePreferences(profile.ridePreferences.copyWith(extraLuggageSpace: v)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _prefSwitch(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return SwitchListTile.adaptive(
      value: value,
      activeColor: AppColors.primary,
      onChanged: onChanged,
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
    );
  }

  void _editTextField(BuildContext context, String label, String initial, ValueChanged<String> onSave) {
    final controller = TextEditingController(text: initial);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Edit $label', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            const SizedBox(height: 14),
            TextField(controller: controller, autofocus: true),
            const SizedBox(height: 16),
            AppPrimaryButton(
              label: 'Save',
              onPressed: () {
                onSave(controller.text.trim());
                Navigator.of(sheetContext).pop();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showGenderPicker(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final g in Gender.values)
                ListTile(
                  title: Text(g.label, style: const TextStyle(fontWeight: FontWeight.w600)),
                  onTap: () {
                    ref.read(profileProvider.notifier).setGender(g);
                    Navigator.of(sheetContext).pop();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
