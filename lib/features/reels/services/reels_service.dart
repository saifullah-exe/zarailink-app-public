import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../../core/services/api_service.dart';
import '../models/reel_models.dart';

/// ZaraiReels endpoints (/api/v1/reels). Every route needs a token.
class ReelsService {
  ReelsService._();

  static final _api = ApiClient.instance;
  static const _base = '/api/v1/reels';

  static String _q(String path, Map<String, Object?> params) {
    final q = <String, String>{
      for (final e in params.entries)
        if (e.value != null && e.value.toString().isNotEmpty) e.key: e.value.toString(),
    };
    return q.isEmpty ? path : '$path?${Uri(queryParameters: q).query}';
  }

  static CursorPage<Reel> _reels(dynamic json) {
    final m = json as Map<String, dynamic>;
    return CursorPage(
      ((m['items'] as List?) ?? []).map((e) => Reel.fromJson(e as Map<String, dynamic>)).toList(),
      m['next_cursor'] as String?,
    );
  }

  // ── Viewing ───────────────────────────────────────────────────────────
  static Future<ReelTags> tags() async => ReelTags.fromJson(await _api.get('$_base/tags') as Map<String, dynamic>);

  /// Personalised "For you". When next_cursor is null, continue with [browse].
  static Future<CursorPage<Reel>> feed({String? cursor, int limit = 10}) async =>
      _reels(await _api.get(_q('$_base/feed', {'cursor': cursor, 'limit': limit})));

  static Future<CursorPage<Reel>> following({String? cursor, int limit = 10}) async =>
      _reels(await _api.get(_q('$_base/following', {'cursor': cursor, 'limit': limit})));

  static Future<CursorPage<Reel>> saved({String? cursor, int limit = 20}) async =>
      _reels(await _api.get(_q('$_base/saved', {'cursor': cursor, 'limit': limit})));

  static Future<CursorPage<Reel>> recent({String? cursor, int limit = 20}) async =>
      _reels(await _api.get(_q('$_base/recent', {'cursor': cursor, 'limit': limit})));

  static Future<List<Reel>> trending({int limit = 20}) async =>
      _reels(await _api.get(_q('$_base/trending', {'limit': limit}))).items;

  /// Browse / search: [crop], [topic] (e.g. disease:leaf_rust), [q] (2–50 chars).
  static Future<CursorPage<Reel>> browse({
    String? crop,
    String? topic,
    String? q,
    String? contributorId,
    String? cursor,
    int limit = 10,
  }) async =>
      _reels(await _api.get(_q('$_base/', {
        'crop': crop,
        'topic': topic,
        'q': q,
        'contributor_id': contributorId,
        'cursor': cursor,
        'limit': limit,
      })));

  static Future<Reel> get(String id) async => Reel.fromJson(await _api.get('$_base/$id') as Map<String, dynamic>);

  // ── Engagement (idempotent) ───────────────────────────────────────────
  static Future<(bool, int)> setLiked(String id, bool liked) async {
    final r = (liked ? await _api.put('$_base/$id/like') : await _api.delete('$_base/$id/like')) as Map<String, dynamic>;
    return (r['liked'] as bool? ?? liked, (r['like_count'] as num?)?.toInt() ?? 0);
  }

  static Future<(bool, int)> setSaved(String id, bool saved) async {
    final r = (saved ? await _api.put('$_base/$id/save') : await _api.delete('$_base/$id/save')) as Map<String, dynamic>;
    return (r['saved'] as bool? ?? saved, (r['save_count'] as num?)?.toInt() ?? 0);
  }

  /// Call after the share sheet closes.
  static Future<int> shared(String id) async =>
      ((await _api.post('$_base/$id/share', const {}) as Map<String, dynamic>)['share_count'] as num?)?.toInt() ?? 0;

  /// Once per reel, when it scrolls off-screen.
  static Future<void> view(String id, double watchPct) =>
      _api.post('$_base/$id/view', {'watch_pct': watchPct.clamp(0, 100).round()});

  // ── Comments ──────────────────────────────────────────────────────────
  static Future<CursorPage<ReelComment>> comments(String reelId, {String? parentId, String? cursor, int limit = 20}) async {
    final m = await _api.get(_q('$_base/$reelId/comments', {'parent_id': parentId, 'cursor': cursor, 'limit': limit}))
        as Map<String, dynamic>;
    return CursorPage(
      ((m['items'] as List?) ?? []).map((e) => ReelComment.fromJson(e as Map<String, dynamic>)).toList(),
      m['next_cursor'] as String?,
    );
  }

  static Future<ReelComment> addComment(String reelId, String text, {String? parentId}) async => ReelComment.fromJson(
        await _api.post('$_base/$reelId/comments', {
          'text_content': text,
          'parent_comment_id': ?parentId,
        }) as Map<String, dynamic>,
      );

  static Future<void> deleteComment(String reelId, String commentId) => _api.delete('$_base/$reelId/comments/$commentId');

  static Future<(bool, int)> setCommentLiked(String reelId, String commentId, bool liked) async {
    final path = '$_base/$reelId/comments/$commentId/like';
    final r = (liked ? await _api.put(path) : await _api.delete(path)) as Map<String, dynamic>;
    return (r['liked'] as bool? ?? liked, (r['like_count'] as num?)?.toInt() ?? 0);
  }

  // ── Contributors ──────────────────────────────────────────────────────
  static Future<ContributorProfile> contributor(String uid) async =>
      ContributorProfile.fromJson(await _api.get('$_base/contributors/$uid') as Map<String, dynamic>);

  static Future<CursorPage<Reel>> contributorReels(String uid, {String? cursor, int limit = 20}) async =>
      _reels(await _api.get(_q('$_base/contributors/$uid/reels', {'cursor': cursor, 'limit': limit})));

  static Future<(bool, int)> setFollowing(String uid, bool follow) async {
    final path = '$_base/contributors/$uid/follow';
    final r = (follow ? await _api.put(path) : await _api.delete(path)) as Map<String, dynamic>;
    return (r['following'] as bool? ?? follow, (r['follower_count'] as num?)?.toInt() ?? 0);
  }

  // ── Authoring (any user) ──────────────────────────────────────────────
  static Future<UploadSignature> uploadSignature() async =>
      UploadSignature.fromJson(await _api.post('$_base/upload-signature', const {}) as Map<String, dynamic>);

  /// Uploads [video] straight to Cloudinary with every signed field
  /// unchanged. [onProgress] gets 0..1.
  static Future<void> uploadVideo(UploadSignature sig, File video, {void Function(double)? onProgress}) async {
    final request = _ProgressMultipartRequest('POST', Uri.parse(sig.uploadUrl), onProgress ?? (_) {})
      ..fields.addAll(sig.fields)
      ..files.add(await http.MultipartFile.fromPath('file', video.path));
    final response = await http.Response.fromStream(await request.send());
    if (response.statusCode < 200 || response.statusCode >= 300) {
      String message = 'Upload failed (${response.statusCode})';
      try {
        final err = (jsonDecode(response.body) as Map<String, dynamic>)['error'];
        if (err is Map && err['message'] != null) message = err['message'].toString();
      } catch (_) {}
      throw ApiException(response.statusCode, message);
    }
  }

  /// Publishes an uploaded video → active (public at once, no review).
  static Future<Reel> create({
    required String publicId,
    required String title,
    String? description,
    List<String> cropTags = const [],
    List<String> topicTags = const [],
  }) async =>
      Reel.fromJson(await _api.post('$_base/', {
        'public_id': publicId,
        'title': title,
        if (description != null && description.isNotEmpty) 'description': description,
        'crop_tags': cropTags,
        'topic_tags': topicTags,
      }) as Map<String, dynamic>);

  static Future<CursorPage<Reel>> mine({String? status, String? cursor, int limit = 20}) async =>
      _reels(await _api.get(_q('$_base/mine', {'status': status, 'cursor': cursor, 'limit': limit})));

  /// Changes the words and tags of my reel, live ones included (409 once an
  /// admin removed it). The video itself cannot change.
  static Future<Reel> update(
    String id, {
    required String title,
    required String description,
    required List<String> cropTags,
    required List<String> topicTags,
  }) async =>
      Reel.fromJson(await _api.patch('$_base/$id', {
        'title': title,
        'description': description,
        'crop_tags': cropTags,
        'topic_tags': topicTags,
      }) as Map<String, dynamic>);

  static Future<void> delete(String id) => _api.delete('$_base/$id');

  /// Owner stats: unique_viewers, total_plays, avg_watch_pct, completion_rate,
  /// like/save/share/comment counts.
  static Future<Map<String, dynamic>> analytics(String id) async =>
      await _api.get('$_base/$id/analytics') as Map<String, dynamic>;
}

/// Multipart request that reports how much of the body has been sent.
class _ProgressMultipartRequest extends http.MultipartRequest {
  final void Function(double) onProgress;
  _ProgressMultipartRequest(super.method, super.url, this.onProgress);

  @override
  http.ByteStream finalize() {
    final stream = super.finalize();
    final total = contentLength;
    var sent = 0;
    return http.ByteStream(stream.transform(StreamTransformer.fromHandlers(
      handleData: (List<int> data, EventSink<List<int>> sink) {
        sent += data.length;
        if (total > 0) onProgress(sent / total);
        sink.add(data);
      },
    )));
  }
}
