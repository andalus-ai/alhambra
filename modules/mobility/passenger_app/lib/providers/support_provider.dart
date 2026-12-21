import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/support_notification_settings_model.dart';

final faqListProvider = Provider<List<FaqItem>>((ref) {
  return const [
    FaqItem(
      question: 'How do I cancel a ride?',
      answer: 'Open your active trip and tap "Cancel ride". Cancellation fees may apply after the driver has been on the way for a few minutes.',
    ),
    FaqItem(
      question: 'How are fares calculated?',
      answer: 'Fares combine a base fare, distance, time, tolls, and demand-based surge pricing. You can view a full breakdown before booking.',
    ),
    FaqItem(
      question: 'What if I left something in the car?',
      answer: 'Use "Report lost item" below to contact your driver directly through our secure relay.',
    ),
    FaqItem(
      question: 'How do refunds work?',
      answer: 'Approved refunds are credited to your original payment method or wallet within 3-5 business days.',
    ),
    FaqItem(
      question: 'Is my trip data private?',
      answer: 'Yes. Your live location is only shared with your driver and any trusted contacts you choose to share your trip with.',
    ),
  ];
});

/// Draft state for submitting a support ticket.
class SupportTicketDraft {
  final SupportIssueType? type;
  final String description;
  final bool submitted;

  const SupportTicketDraft({this.type, this.description = '', this.submitted = false});

  SupportTicketDraft copyWith({SupportIssueType? type, String? description, bool? submitted}) {
    return SupportTicketDraft(
      type: type ?? this.type,
      description: description ?? this.description,
      submitted: submitted ?? this.submitted,
    );
  }
}

class SupportTicketNotifier extends StateNotifier<SupportTicketDraft> {
  SupportTicketNotifier() : super(const SupportTicketDraft());

  void selectType(SupportIssueType type) => state = state.copyWith(type: type);

  void setDescription(String value) => state = state.copyWith(description: value);

  void submit() => state = state.copyWith(submitted: true);

  void reset() => state = const SupportTicketDraft();
}

final supportTicketProvider = StateNotifierProvider.autoDispose<SupportTicketNotifier, SupportTicketDraft>((ref) {
  return SupportTicketNotifier();
});
