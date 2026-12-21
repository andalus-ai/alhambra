/// A single message in the passenger <-> driver in-app chat (2.11 Communication).
class ChatMessage {
  final String id;
  final String text;
  final bool fromPassenger;
  final DateTime sentAt;
  final bool isQuickReply;

  const ChatMessage({
    required this.id,
    required this.text,
    required this.fromPassenger,
    required this.sentAt,
    this.isQuickReply = false,
  });
}

/// Predefined quick replies shown above the chat input.
const List<String> quickReplyOptions = [
  "I'm on my way",
  'Almost there',
  "I'll be 2 minutes",
  'Please wait for me',
  'Thank you!',
];
