import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart' show MediaType;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/services/api_service.dart';
import '../models/support_models.dart';

/// The two feedback endpoints (SDS Module 13).
abstract class FeedbackApi {
  Future<FeedbackItem> submit(FeedbackDraft draft);
  Future<List<FeedbackItem>> mine();
}

class HttpFeedbackApi implements FeedbackApi {
  const HttpFeedbackApi();

  static const path = '/api/v1/feedback';

  static MediaType _imageType(String file) =>
      file.toLowerCase().endsWith('.png') ? MediaType('image', 'png') : MediaType('image', 'jpeg');

  @override
  Future<FeedbackItem> submit(FeedbackDraft draft) async {
    final shot = draft.screenshotPath;
    final hasShot = shot != null && File(shot).existsSync();
    final json = await ApiClient.instance.postForm(
      path,
      fields: draft.fields,
      files: hasShot ? {'screenshot': (path: shot, type: _imageType(shot))} : const {},
    );
    return FeedbackItem.fromJson(Map<String, dynamic>.from(json as Map));
  }

  @override
  Future<List<FeedbackItem>> mine() async {
    final json = await ApiClient.instance.get('$path/mine?limit=50');
    return [
      for (final j in (json as List? ?? const []))
        if (j is Map) FeedbackItem.fromJson(Map<String, dynamic>.from(j)),
    ];
  }
}

/// Drafts waiting for a connection, oldest first, in SharedPreferences.
class SupportOutbox {
  static const _key = 'support_outbox_v1';

  Future<List<FeedbackDraft>> load() async {
    try {
      final raw = (await SharedPreferences.getInstance()).getString(_key);
      if (raw == null) return [];
      return [
        for (final j in jsonDecode(raw) as List)
          if (j is Map) FeedbackDraft.fromJson(Map<String, dynamic>.from(j)),
      ];
    } catch (_) {
      return [];
    }
  }

  Future<void> _save(List<FeedbackDraft> drafts) async {
    final prefs = await SharedPreferences.getInstance();
    if (drafts.isEmpty) {
      await prefs.remove(_key);
    } else {
      await prefs.setString(_key, jsonEncode([for (final d in drafts) d.toJson()]));
    }
  }

  Future<void> add(FeedbackDraft d) async => _save([...(await load()).where((x) => x.localId != d.localId), d]);

  Future<void> remove(String localId) async => _save([...(await load()).where((x) => x.localId != localId)]);
}

/// Sends feedback now when it can, keeps it on the phone when it cannot,
/// and sends what is waiting once the connection is back (FR13.1, and the
/// SDS event "If ticketing service is unavailable: queue ticket locally and
/// retry on next connection").
class SupportRepository {
  final FeedbackApi api;
  final SupportOutbox outbox;

  /// Where screenshots of queued drafts are copied; null in tests.
  final Future<Directory?> Function() filesDir;

  SupportRepository({
    this.api = const HttpFeedbackApi(),
    SupportOutbox? outbox,
    Future<Directory?> Function()? filesDir,
  }) : outbox = outbox ?? SupportOutbox(),
       filesDir = filesDir ?? _appFilesDir;

  static Future<Directory?> _appFilesDir() async {
    try {
      final dir = Directory('${(await getApplicationDocumentsDirectory()).path}/support_outbox');
      return dir.create(recursive: true);
    } catch (_) {
      return null;
    }
  }

  /// No connection, a timeout, the server down, the daily limit or a lost
  /// session: worth trying again later. A 4xx about the content is not.
  static bool isRetryable(Object e) =>
      e is SocketException ||
      e is TimeoutException ||
      e is http.ClientException ||
      e is HandshakeException ||
      e is HttpException ||
      (e is ApiException && (e.statusCode >= 500 || const {401, 408, 429}.contains(e.statusCode)));

  /// Sends [draft]. A retryable failure saves it in the outbox ([Queued]);
  /// a 429 or any other failure is thrown so the screen can explain it.
  /// [queueOn429] is for drafts that must not be lost (ZaraiDost escalation).
  Future<SubmitOutcome> submit(FeedbackDraft draft, {bool queueOn429 = false}) async {
    try {
      final item = await api.submit(draft);
      unawaited(_deleteShot(draft));
      return Sent(item);
    } catch (e) {
      final limit = e is ApiException && e.statusCode == 429;
      if (!isRetryable(e) || (limit && !queueOn429)) rethrow;
      final kept = await _keepShot(draft);
      await outbox.add(kept);
      return Queued(kept);
    }
  }

  /// Sends every waiting draft, oldest first. Stops at the first one that
  /// still cannot go (no point trying the rest offline). Returns what was sent.
  Future<List<FeedbackItem>> flush() async {
    final sent = <FeedbackItem>[];
    for (final d in await outbox.load()) {
      try {
        sent.add(await api.submit(d));
        await outbox.remove(d.localId);
        unawaited(_deleteShot(d));
      } catch (e) {
        if (isRetryable(e)) break;
        // The server refused its content (e.g. a 422): it will never go, so drop it.
        dev.log('[support] dropping queued feedback ${d.localId}: $e', name: 'support');
        await outbox.remove(d.localId);
        unawaited(_deleteShot(d));
      }
    }
    return sent;
  }

  /// Copies the screenshot into the app's folder: the gallery or picker
  /// cache file may be gone by the time the draft is sent.
  Future<FeedbackDraft> _keepShot(FeedbackDraft d) async {
    final src = d.screenshotPath;
    if (src == null) return d;
    final dir = await filesDir();
    if (dir == null || src.startsWith(dir.path)) return d;
    try {
      final ext = src.toLowerCase().endsWith('.png') ? 'png' : 'jpg';
      final copy = await File(src).copy('${dir.path}/${d.localId}.$ext');
      return FeedbackDraft(
        localId: d.localId,
        category: d.category,
        title: d.title,
        description: d.description,
        screenshotPath: copy.path,
        createdAt: d.createdAt,
      );
    } catch (_) {
      return d; // keep the text even if the picture could not be kept
    }
  }

  Future<void> _deleteShot(FeedbackDraft d) async {
    final p = d.screenshotPath;
    final dir = await filesDir();
    if (p == null || dir == null || !p.startsWith(dir.path)) return; // only our own copies
    try {
      await File(p).delete();
    } catch (_) {}
  }
}
