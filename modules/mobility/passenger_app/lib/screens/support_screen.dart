import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/constants/app_colors.dart';
import '../models/support_notification_settings_model.dart';
import '../providers/support_provider.dart';
import '../services/phone_service.dart';
import '../widgets/common/app_primary_button.dart';
import '../widgets/common/section_header.dart';
import '../widgets/support/support_widgets.dart';
import 'call_screen.dart';
import 'chat_screen.dart';

/// 2.19 Support
/// FAQs, live chat, call support, report lost item, request refund,
/// dispute fare, driver complaints, technical issues.
class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final faqs = ref.watch(faqListProvider);
    final ticket = ref.watch(supportTicketProvider);
    final ticketNotifier = ref.read(supportTicketProvider.notifier);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text('Help & Support')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        children: [
          Row(
            children: [
              Expanded(
                child: _QuickContactCard(
                  icon: Icons.chat_bubble_rounded,
                  label: 'Live chat',
                  color: AppColors.primary,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const ChatScreen(driverName: 'Support Agent')),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _QuickContactCard(
                  icon: Icons.call_rounded,
                  label: 'Call support',
                  color: AppColors.success,
                  onTap: () => _showCallOptions(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          SectionHeader(title: 'Report an issue'),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.05,
            children: [
              for (final type in SupportIssueType.values)
                SupportIssueCard(
                  type: type,
                  selected: ticket.type == type,
                  onTap: () => ticketNotifier.selectType(type),
                ),
            ],
          ),
          if (ticket.type != null) ...[
            const SizedBox(height: 16),
            TextField(
              maxLines: 4,
              onChanged: ticketNotifier.setDescription,
              decoration: InputDecoration(hintText: 'Describe your ${ticket.type!.label.toLowerCase()}…'),
            ),
            const SizedBox(height: 14),
            AppPrimaryButton(
              label: 'Submit ticket',
              icon: Icons.send_rounded,
              onPressed: ticket.description.trim().isEmpty
                  ? null
                  : () {
                      ticketNotifier.submit();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Support ticket submitted — we\'ll follow up by email')),
                      );
                      ticketNotifier.reset();
                    },
            ),
          ],
          const SizedBox(height: 22),
          SectionHeader(title: 'Frequently asked questions'),
          for (final faq in faqs) FaqTile(item: faq),
        ],
      ),
    );
  }

  void _showCallOptions(BuildContext context) {
    const supportPhoneNumber = '+622130002000';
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
              ListTile(
                leading: const Icon(Icons.support_agent_rounded, color: AppColors.primary),
                title: const Text('Call in-app', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text('Free, works without cellular minutes', style: TextStyle(fontSize: 11.5)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const CallScreen(calleeName: 'Support Center')),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.phone_forwarded_rounded, color: AppColors.success),
                title: const Text('Call via phone app', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: const Text(supportPhoneNumber, style: TextStyle(fontSize: 11.5)),
                onTap: () async {
                  Navigator.of(sheetContext).pop();
                  final launched = await PhoneService().call(supportPhoneNumber);
                  if (!launched && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Could not open the phone dialer on this device')),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickContactCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickContactCard({required this.icon, required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18)),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: color.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 8),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}
