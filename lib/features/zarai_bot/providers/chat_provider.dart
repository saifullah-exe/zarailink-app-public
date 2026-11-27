import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../crop/models/crop_models.dart' show newUuid;
import '../models/chat_models.dart';
import '../services/assistant_context.dart';
import '../services/assistant_service.dart';

class ChatState {
  final String conversationId;
  final List<ChatMessage> messages;
  final bool sending;

  /// Crop the conversation is about (SDS Fig 3.7: "select a crop or plot
  /// for context"); null = general.
  final String? focusCropId;

  const ChatState({required this.conversationId, this.messages = const [], this.sending = false, this.focusCropId});

  ChatState copyWith({List<ChatMessage>? messages, bool? sending, String? focusCropId, bool clearFocus = false}) =>
      ChatState(
        conversationId: conversationId,
        messages: messages ?? this.messages,
        sending: sending ?? this.sending,
        focusCropId: clearFocus ? null : (focusCropId ?? this.focusCropId),
      );
}

class ChatNotifier extends Notifier<ChatState> {
  static const _key = 'dost_chat_v1';
  static const _keep = 40; // messages kept on the phone
  static const _historyTurns = 8; // messages sent as context

  @override
  ChatState build() {
    _restore();
    return ChatState(conversationId: newUuid());
  }

  Future<void> _restore() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return;
      final j = jsonDecode(raw) as Map<String, dynamic>;
      final msgs = [for (final m in j['messages'] as List) ChatMessage.fromJson(Map<String, dynamic>.from(m as Map))];
      // Only restore if nothing was asked meanwhile.
      if (state.messages.isEmpty) {
        state = ChatState(conversationId: '${j['conversation_id']}', messages: msgs, focusCropId: state.focusCropId);
      }
    } catch (_) {
      // nothing saved / storage unavailable
    }
  }

  Future<void> _persist() async {
    try {
      final msgs = state.messages.length > _keep
          ? state.messages.sublist(state.messages.length - _keep)
          : state.messages;
      await (await SharedPreferences.getInstance()).setString(
        _key,
        jsonEncode({
          'conversation_id': state.conversationId,
          'messages': [for (final m in msgs) m.toJson()],
        }),
      );
    } catch (_) {}
  }

  void setFocus(String? cropId) =>
      state = cropId == null ? state.copyWith(clearFocus: true) : state.copyWith(focusCropId: cropId);

  void newChat() {
    state = ChatState(conversationId: newUuid(), focusCropId: state.focusCropId);
    unawaited(_persist());
  }

  /// Sends [text]; returns the reply (or null when [text] is blank or a
  /// question is already being answered).
  Future<ChatMessage?> send(String text, {required String lang, bool byVoice = false}) async {
    final q = text.trim();
    if (q.isEmpty || state.sending) return null;
    final user = ChatMessage(
      id: newUuid(),
      fromUser: true,
      text: q,
      at: DateTime.now(),
      focusCropId: state.focusCropId,
      byVoice: byVoice,
    );
    final history = state.messages.length > _historyTurns
        ? state.messages.sublist(state.messages.length - _historyTurns)
        : state.messages;
    state = state.copyWith(messages: [...state.messages, user], sending: true);

    ChatMessage reply;
    try {
      final ctx = await ref.read(assistantContextProvider)(focusCropId: state.focusCropId, lang: lang);
      reply = await ref
          .read(dostServiceProvider)
          .ask(
            DostRequest(
              conversationId: state.conversationId,
              message: q,
              lang: lang,
              byVoice: byVoice,
              history: history,
              focusCropId: state.focusCropId,
              context: ctx,
            ),
          );
    } catch (_) {
      reply = OfflineDost.answer(q, const {}, lang, focusCropId: state.focusCropId);
    }
    state = state.copyWith(messages: [...state.messages, reply], sending: false);
    unawaited(_persist());
    return reply;
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(ChatNotifier.new);
