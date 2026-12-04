import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/l10n/app_strings.dart';
import '../../crop/models/crop_models.dart' show newUuid;
import '../../support/escalation.dart';
import '../../support/models/support_models.dart';
import '../../support/providers/support_providers.dart';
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

  /// The reply the user answered "no" to "Connect with a support agent?" for.
  final String? dismissedFor;

  /// A support ticket is being created from this chat.
  final bool escalating;

  const ChatState({
    required this.conversationId,
    this.messages = const [],
    this.sending = false,
    this.focusCropId,
    this.dismissedFor,
    this.escalating = false,
  });

  /// SDS Module 13 FR13.4: two unresolved answers in a row → offer a person.
  bool get offerEscalation => !sending && !escalating && shouldOfferEscalation(messages, dismissedFor: dismissedFor);

  ChatState copyWith({
    List<ChatMessage>? messages,
    bool? sending,
    String? focusCropId,
    bool clearFocus = false,
    String? dismissedFor,
    bool? escalating,
  }) => ChatState(
    conversationId: conversationId,
    messages: messages ?? this.messages,
    sending: sending ?? this.sending,
    focusCropId: clearFocus ? null : (focusCropId ?? this.focusCropId),
    dismissedFor: dismissedFor ?? this.dismissedFor,
    escalating: escalating ?? this.escalating,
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
        state = ChatState(
          conversationId: '${j['conversation_id']}',
          messages: msgs,
          focusCropId: state.focusCropId,
          dismissedFor: j['dismissed_for'] as String?,
        );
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
          'dismissed_for': state.dismissedFor,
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

  /// "Didn't help" on an answer (tap again to undo).
  void toggleUnhelpful(String messageId) {
    state = state.copyWith(
      messages: [for (final m in state.messages) m.id == messageId ? m.copyWith(unhelpful: !m.unhelpful) : m],
    );
    unawaited(_persist());
  }

  /// "No thanks" to the support offer: not asked again until two more
  /// answers fail.
  void dismissEscalation() {
    final last = state.messages.lastWhere((m) => !m.fromUser);
    state = state.copyWith(dismissedFor: last.id);
    unawaited(_persist());
  }

  /// Creates a support ticket with the whole conversation. Without a
  /// connection it is saved and sent later; the chat says which.
  /// Throws only when the server refuses it for good.
  Future<SubmitOutcome?> escalate() async {
    if (state.escalating) return null;
    state = state.copyWith(escalating: true);
    try {
      final draft = FeedbackDraft.build(
        localId: newUuid(),
        category: FeedbackCategory.support,
        title: escalationTitle(state.messages),
        description: supportLog(state.messages),
      )!;
      final outcome = await ref.read(supportRepositoryProvider).submit(draft, queueOn429: true);
      final ticket = outcome is Sent ? outcome.item.ticketNo : null;
      final note = ChatMessage(
        id: newUuid(),
        fromUser: false,
        text: ticket == null ? tr('sup_escalate_queued') : tr('sup_escalate_done', {'ticket': ticket}),
        source: AnswerSource.rules,
        at: DateTime.now(),
        escalation: true,
        ticket: ticket,
      );
      state = state.copyWith(messages: [...state.messages, note], escalating: false);
      unawaited(_persist());
      return outcome;
    } catch (_) {
      state = state.copyWith(escalating: false);
      rethrow;
    }
  }
}

final chatProvider = NotifierProvider<ChatNotifier, ChatState>(ChatNotifier.new);
