/// ZaraiDost chat data (SDS Module 3 FR3.3, Fig 3.7). The same JSON shape is
/// used by zarai_brain (/api/v1/assistant/chat) and the backend proxy
/// (/api/v1/advisory/chat); see lib/frontend/module3_crop_advisory_backend.md.
library;

/// Next steps the assistant may suggest. Anything else in a reply is dropped.
enum DostActionType {
  openDiseaseScan('open_disease_scan'),
  openSoil('open_soil'),
  openCropHub('open_crop_hub'),
  openCropDashboard('open_crop_dashboard'),
  openPlantingAdvisor('open_planting_advisor'),
  addCrop('add_crop'),
  logTreatment('log_treatment'),
  openMandi('open_mandi'),
  openMarketRates('open_market_rates'),
  openOrders('open_orders'),
  openCommonQuestions('open_common_questions'),
  // Help & Support (SDS Module 13); offered by the phone when it has no answer.
  openSupport('open_support');

  final String api;
  const DostActionType(this.api);

  static DostActionType? parse(Object? s) {
    for (final t in values) {
      if (t.api == s) return t;
    }
    return null;
  }
}

class DostAction {
  final DostActionType type;
  final String? crop; // app crop name
  final String? cropId;
  const DostAction(this.type, {this.crop, this.cropId});

  static DostAction? fromJson(Object? j) {
    if (j is! Map) return null;
    final t = DostActionType.parse(j['type']);
    if (t == null) return null;
    final crop = j['crop'] is String && (j['crop'] as String).trim().isNotEmpty ? (j['crop'] as String).trim() : null;
    final id = j['crop_id'] is String && (j['crop_id'] as String).isNotEmpty ? j['crop_id'] as String : null;
    return DostAction(t, crop: crop, cropId: id);
  }

  Map<String, dynamic> toJson() => {'type': type.api, 'crop': crop, 'crop_id': cropId};
}

class SourceRef {
  final String id, title;
  const SourceRef(this.id, this.title);
  static SourceRef? fromJson(Object? j) {
    if (j is! Map) return null;
    final title = '${j['title'] ?? ''}'.trim();
    return title.isEmpty ? null : SourceRef('${j['id'] ?? title}', title);
  }

  Map<String, dynamic> toJson() => {'id': id, 'title': title};
}

/// Where an answer came from: llm (RAG + model), retrieval (knowledge text
/// without the model), rules / offline (built on the phone), error.
enum AnswerSource { llm, retrieval, rules, offline, error }

AnswerSource sourceFrom(Object? s) => switch (s) {
  'llm' => AnswerSource.llm,
  'retrieval' => AnswerSource.retrieval,
  'rules' => AnswerSource.rules,
  'offline' => AnswerSource.offline,
  'error' => AnswerSource.error,
  _ => AnswerSource.llm,
};

class ChatMessage {
  final String id;
  final bool fromUser;
  final String text;

  /// Optional heading (an offline FAQ answer shows its question).
  final String? title;

  /// FR3.3: long answers are cut to key action points for low literacy.
  final List<String> keyPoints;
  final List<DostAction> actions;
  final List<String> followUps;
  final List<SourceRef> sources;
  final AnswerSource source;
  final DateTime at;
  final String? focusCropId;
  final bool byVoice;

  /// The assistant had no answer (offline fallback or a server error).
  final bool fallback;

  /// The user said the answer did not solve their problem.
  final bool unhelpful;

  /// A note about a human support ticket made from this chat (SDS Module 13
  /// FR13.4): [ticket] is its number, or null while it waits for a connection.
  final bool escalation;
  final String? ticket;

  const ChatMessage({
    required this.id,
    required this.fromUser,
    required this.text,
    required this.at,
    this.title,
    this.keyPoints = const [],
    this.actions = const [],
    this.followUps = const [],
    this.sources = const [],
    this.source = AnswerSource.llm,
    this.focusCropId,
    this.byVoice = false,
    this.fallback = false,
    this.unhelpful = false,
    this.escalation = false,
    this.ticket,
  });

  /// The answer did not resolve the question (counts towards escalation).
  bool get unresolved => !fromUser && !escalation && (fallback || unhelpful || source == AnswerSource.error);

  ChatMessage copyWith({bool? unhelpful}) => ChatMessage(
    id: id,
    fromUser: fromUser,
    text: text,
    at: at,
    title: title,
    keyPoints: keyPoints,
    actions: actions,
    followUps: followUps,
    sources: sources,
    source: source,
    focusCropId: focusCropId,
    byVoice: byVoice,
    fallback: fallback,
    unhelpful: unhelpful ?? this.unhelpful,
    escalation: escalation,
    ticket: ticket,
  );

  /// Text read aloud: the answer plus its key points.
  String get spoken => [text, ...keyPoints].where((s) => s.trim().isNotEmpty).join('۔ ');

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
    id: '${j['id']}',
    fromUser: j['from_user'] == true,
    text: '${j['text'] ?? ''}',
    title: j['title'] as String?,
    keyPoints: [for (final k in (j['key_points'] as List? ?? const [])) '$k'],
    actions: [for (final a in (j['actions'] as List? ?? const [])) ?DostAction.fromJson(a)],
    followUps: [for (final f in (j['follow_ups'] as List? ?? const [])) '$f'],
    sources: [for (final s in (j['sources'] as List? ?? const [])) ?SourceRef.fromJson(s)],
    source: sourceFrom(j['source']),
    at: DateTime.tryParse('${j['at']}') ?? DateTime.now(),
    focusCropId: j['focus_crop_id'] as String?,
    byVoice: j['by_voice'] == true,
    fallback: j['fallback'] == true,
    unhelpful: j['unhelpful'] == true,
    escalation: j['escalation'] == true,
    ticket: j['ticket'] as String?,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'from_user': fromUser,
    'text': text,
    'title': title,
    'key_points': keyPoints,
    'actions': [for (final a in actions) a.toJson()],
    'follow_ups': followUps,
    'sources': [for (final s in sources) s.toJson()],
    'source': source.name,
    'at': at.toIso8601String(),
    'focus_crop_id': focusCropId,
    'by_voice': byVoice,
    'fallback': fallback,
    'unhelpful': unhelpful,
    'escalation': escalation,
    'ticket': ticket,
  };
}

/// What the phone sends for one question.
class DostRequest {
  final String conversationId;
  final String message;
  final String lang; // 'ur' | 'en' (answer language)
  final bool byVoice;
  final List<ChatMessage> history; // oldest first, already trimmed
  final String? focusCropId;
  final Map<String, dynamic> context;

  const DostRequest({
    required this.conversationId,
    required this.message,
    required this.lang,
    required this.history,
    required this.context,
    this.byVoice = false,
    this.focusCropId,
  });

  Map<String, dynamic> toJson() => {
    'conversation_id': conversationId,
    'message': message,
    'lang': lang,
    'input_mode': byVoice ? 'voice' : 'text',
    'history': [
      for (final m in history)
        if (!m.escalation)
        {
          'role': m.fromUser ? 'user' : 'assistant',
          'content': m.keyPoints.isEmpty ? m.text : '${m.text}\n- ${m.keyPoints.join('\n- ')}',
        },
    ],
    'focus_crop_id': focusCropId,
    'context': context,
  };
}

/// Parses a reply from zarai_brain or the backend proxy. Unknown actions are
/// dropped, empty answers rejected (null).
ChatMessage? parseReply(Object? json, {required String id, String? focusCropId}) {
  if (json is Map && json['data'] is Map) json = json['data'];
  if (json is! Map) return null;
  final answer = '${json['answer'] ?? ''}'.trim();
  if (answer.isEmpty) return null;
  List<String> strings(Object? l, int max) => [
    for (final x in (l is List ? l : const []))
      if ('$x'.trim().isNotEmpty) '$x'.trim(),
  ].take(max).toList();
  final source = sourceFrom(json['source']);
  return ChatMessage(
    id: id,
    fromUser: false,
    text: answer,
    fallback: source == AnswerSource.error,
    title: json['title'] is String ? json['title'] as String : null,
    keyPoints: strings(json['key_points'], 5),
    actions: [
      for (final a in (json['actions'] is List ? json['actions'] as List : const [])) ?DostAction.fromJson(a),
    ].take(3).toList(),
    followUps: strings(json['follow_ups'], 3),
    sources: [
      for (final s in (json['sources'] is List ? json['sources'] as List : const [])) ?SourceRef.fromJson(s),
    ].take(4).toList(),
    source: source,
    at: DateTime.now(),
    focusCropId: focusCropId,
  );
}
