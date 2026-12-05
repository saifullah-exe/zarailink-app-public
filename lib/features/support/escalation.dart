/// ZaraiDost → human support (SDS Module 13 FR13.4 and the event table
/// "Escalation Detected": unresolved after two consecutive exchanges →
/// "Connect with a support agent?" → a ticket with the full conversation).
library;

import '../zarai_bot/models/chat_models.dart';
import 'models/support_models.dart';

/// Unresolved answers in a row that make ZaraiDost offer a person.
const escalateAfter = 2;

/// True when the last [escalateAfter] assistant replies all failed to
/// resolve the question, nothing was escalated since, and the user has not
/// already said "no" to the offer for this latest reply ([dismissedFor]).
bool shouldOfferEscalation(List<ChatMessage> messages, {String? dismissedFor}) {
  var unresolved = 0;
  for (final m in messages.reversed) {
    if (m.fromUser) continue;
    if (m.escalation || !m.unresolved) break;
    unresolved++;
  }
  if (unresolved < escalateAfter) return false;
  final last = messages.lastWhere((m) => !m.fromUser);
  return last.id != dismissedFor;
}

/// The conversation as plain text for the support team (newest kept when
/// it is too long for the ticket).
String supportLog(List<ChatMessage> messages, {int maxChars = FeedbackLimits.descriptionMax}) {
  const header = 'ZaraiDost conversation (escalated after unresolved answers):\n';
  final lines = <String>[
    for (final m in messages)
      if (!m.escalation)
        [
          '[${_hhmm(m.at)}] ${m.fromUser ? 'User' : 'ZaraiDost'}'
              '${m.byVoice ? ' (voice)' : ''}'
              '${m.unhelpful ? ' [marked not helpful]' : ''}'
              '${m.fallback ? ' [no answer]' : ''}: ',
          if (m.title != null) '${m.title}\n',
          m.text,
          for (final p in m.keyPoints) '\n- $p',
        ].join(),
  ];
  // Drop the oldest lines until it fits; the latest exchanges matter most.
  var body = lines.join('\n');
  while (header.length + body.length > maxChars && lines.length > 1) {
    lines.removeAt(0);
    body = '…\n${lines.join('\n')}';
  }
  final all = '$header$body';
  return all.length > maxChars ? all.substring(all.length - maxChars) : all;
}

/// Ticket title: the user's first question in this run of unresolved answers.
String escalationTitle(List<ChatMessage> messages) {
  final asked = messages.where((m) => m.fromUser).map((m) => m.text.trim()).where((t) => t.isNotEmpty).toList();
  final q = asked.length >= escalateAfter ? asked[asked.length - escalateAfter] : (asked.lastOrNull ?? '');
  final t = 'ZaraiDost: ${q.replaceAll(RegExp(r'\s+'), ' ')}';
  return t.length > 120 ? '${t.substring(0, 119)}…' : t;
}

String _hhmm(DateTime t) => '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
