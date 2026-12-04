/// Feedback and Support data (SDS Module 13, FR13.1–FR13.4).
///
/// Backend contract (zarailink-be `app/api/v1/feedback.py`):
///   POST /api/v1/feedback       multipart: category, title, description?, screenshot?
///   GET  /api/v1/feedback/mine  newest first
/// `category` is bug | feature | general | support, where `support` is a
/// callback request or a ZaraiDost escalation (the admin list shows the
/// user's phone number for it).
library;

/// What the user is sending. [api] is the backend's value.
enum FeedbackCategory {
  bug('bug'),
  feature('feature'),
  general('general'),
  support('support');

  final String api;
  const FeedbackCategory(this.api);

  static FeedbackCategory parse(Object? s) =>
      values.firstWhere((c) => c.api == s, orElse: () => FeedbackCategory.general);
}

/// Backend limits (app/schemas/feedback.py, app/services/feedback_service.py).
class FeedbackLimits {
  FeedbackLimits._();
  static const titleMin = 3;
  static const titleMax = 255;
  static const descriptionMax = 5000;
  static const screenshotMaxBytes = 5 * 1024 * 1024;
}

/// One entry as the server returns it (FeedbackOut).
class FeedbackItem {
  final String id;
  final FeedbackCategory category;
  final String title;
  final String? description;
  final String? screenshotUrl;

  /// open | in_review | resolved
  final String status;
  final DateTime createdAt;

  const FeedbackItem({
    required this.id,
    required this.category,
    required this.title,
    required this.status,
    required this.createdAt,
    this.description,
    this.screenshotUrl,
  });

  factory FeedbackItem.fromJson(Map<String, dynamic> j) => FeedbackItem(
    id: '${j['id']}',
    category: FeedbackCategory.parse(j['category']),
    title: '${j['title'] ?? ''}',
    description: j['description'] as String?,
    screenshotUrl: j['screenshot_url'] as String?,
    status: '${j['status'] ?? 'open'}',
    createdAt: DateTime.tryParse('${j['created_at']}')?.toLocal() ?? DateTime.now(),
  );

  /// Short reference the user can read out on the phone, e.g. "#3F2A9C1B".
  String get ticketNo => ticketNumber(id);
}

String ticketNumber(String id) => '#${id.replaceAll('-', '').substring(0, 8).toUpperCase()}';

/// Something the user wants sent. Kept on the phone until the server has it
/// (FR13.1: "If offline, the entry is queued locally and submitted
/// automatically when connectivity is restored").
class FeedbackDraft {
  /// Phone-side id, used to find the draft in the outbox.
  final String localId;
  final FeedbackCategory category;
  final String title;
  final String? description;

  /// A copy of the picked image inside the app's own folder, so it is still
  /// there when the queued draft is sent later.
  final String? screenshotPath;
  final DateTime createdAt;

  const FeedbackDraft({
    required this.localId,
    required this.category,
    required this.title,
    required this.createdAt,
    this.description,
    this.screenshotPath,
  });

  /// Trimmed to what the backend accepts; null when the title is too short.
  static FeedbackDraft? build({
    required String localId,
    required FeedbackCategory category,
    required String title,
    String? description,
    String? screenshotPath,
    DateTime? now,
  }) {
    final t = title.trim().replaceAll(RegExp(r'\s+'), ' ');
    if (t.length < FeedbackLimits.titleMin) return null;
    final d = description?.trim();
    return FeedbackDraft(
      localId: localId,
      category: category,
      title: t.length > FeedbackLimits.titleMax ? t.substring(0, FeedbackLimits.titleMax) : t,
      description: d == null || d.isEmpty
          ? null
          : (d.length > FeedbackLimits.descriptionMax ? d.substring(0, FeedbackLimits.descriptionMax) : d),
      screenshotPath: screenshotPath,
      createdAt: now ?? DateTime.now(),
    );
  }

  Map<String, String> get fields => {'category': category.api, 'title': title, 'description': ?description};

  factory FeedbackDraft.fromJson(Map<String, dynamic> j) => FeedbackDraft(
    localId: '${j['local_id']}',
    category: FeedbackCategory.parse(j['category']),
    title: '${j['title']}',
    description: j['description'] as String?,
    screenshotPath: j['screenshot_path'] as String?,
    createdAt: DateTime.tryParse('${j['created_at']}') ?? DateTime.now(),
  );

  Map<String, dynamic> toJson() => {
    'local_id': localId,
    'category': category.api,
    'title': title,
    'description': description,
    'screenshot_path': screenshotPath,
    'created_at': createdAt.toIso8601String(),
  };
}

/// What happened to a submission.
sealed class SubmitOutcome {
  const SubmitOutcome();
}

/// The server has it; [item] carries the ticket id.
class Sent extends SubmitOutcome {
  final FeedbackItem item;
  const Sent(this.item);
}

/// No connection (or the server is down): saved on the phone, sent later.
class Queued extends SubmitOutcome {
  final FeedbackDraft draft;
  const Queued(this.draft);
}

/// Support team hours (FR13.3: "Support availability hours must be displayed
/// before the request is initiated"). Pakistan time (UTC+5, no daylight
/// saving), whatever the phone's own time zone is.
class SupportHours {
  /// Monday = 1 … Sunday = 7, as [DateTime.weekday].
  final Set<int> days;
  final int openHour, closeHour; // 24 h, close is exclusive

  const SupportHours({required this.days, required this.openHour, required this.closeHour});

  // ponytail: fixed in the app; move to a backend setting if the team's hours change often
  static const zarailink = SupportHours(days: {1, 2, 3, 4, 5, 6}, openHour: 9, closeHour: 17);

  static DateTime pakistanTime(DateTime now) => now.toUtc().add(const Duration(hours: 5));

  bool isOpen(DateTime now) {
    final pk = pakistanTime(now);
    return days.contains(pk.weekday) && pk.hour >= openHour && pk.hour < closeHour;
  }

  /// Next opening time in Pakistan time (wall clock fields), or null if open now.
  DateTime? nextOpening(DateTime now) {
    if (isOpen(now)) return null;
    final pk = pakistanTime(now);
    var day = DateTime.utc(pk.year, pk.month, pk.day, openHour);
    if (!pk.isBefore(day)) day = day.add(const Duration(days: 1));
    while (!days.contains(day.weekday)) {
      day = day.add(const Duration(days: 1));
    }
    return day;
  }
}
