import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/chat_message_model.dart';

/// Manages the in-app chat thread with the driver (2.11 Communication).
/// Simulates a short auto-reply so the chat screen feels alive without a
/// real backend.
class ChatNotifier extends StateNotifier<List<ChatMessage>> {
  ChatNotifier()
      : super([
          ChatMessage(
            id: 'm0',
            text: "Hi! I'm on my way to pick you up.",
            fromPassenger: false,
            sentAt: DateTime.now().subtract(const Duration(minutes: 2)),
          ),
        ]);

  void send(String text) {
    if (text.trim().isEmpty) return;
    state = [
      ...state,
      ChatMessage(id: 'm${state.length}', text: text.trim(), fromPassenger: true, sentAt: DateTime.now()),
    ];
    _simulateReply();
  }

  void _simulateReply() {
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      final replies = [
        'Got it, thank you!',
        "Sure, I'll be there shortly.",
        'No problem at all.',
        'Understood 👍',
      ];
      state = [
        ...state,
        ChatMessage(
          id: 'm${state.length}',
          text: replies[Random().nextInt(replies.length)],
          fromPassenger: false,
          sentAt: DateTime.now(),
        ),
      ];
    });
  }
}

final chatProvider = StateNotifierProvider.autoDispose<ChatNotifier, List<ChatMessage>>((ref) {
  return ChatNotifier();
});
