import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/reel_models.dart';
import '../services/reels_service.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';

enum ReelFeedKind { forYou, following, saved, recent, browse, contributor, mine }

/// Which list of reels: a feed, a filter, a contributor's reels or my uploads.
class ReelFeedKey {
  final ReelFeedKind kind;
  final String? crop, topic, query, contributorId;
  const ReelFeedKey(this.kind, {this.crop, this.topic, this.query, this.contributorId});

  static const forYou = ReelFeedKey(ReelFeedKind.forYou);
  static const following = ReelFeedKey(ReelFeedKind.following);
  static const saved = ReelFeedKey(ReelFeedKind.saved);
  static const recent = ReelFeedKey(ReelFeedKind.recent);
  static const mine = ReelFeedKey(ReelFeedKind.mine);

  @override
  bool operator ==(Object other) =>
      other is ReelFeedKey &&
      other.kind == kind &&
      other.crop == crop &&
      other.topic == topic &&
      other.query == query &&
      other.contributorId == contributorId;

  @override
  int get hashCode => Object.hash(kind, crop, topic, query, contributorId);
}

class ReelFeedState {
  final List<Reel> items;
  final String? cursor;
  final bool hasMore;
  final bool loadingMore;

  /// For you ran out of personalised reels and now pages through browse.
  final bool browsing;

  const ReelFeedState({
    this.items = const [],
    this.cursor,
    this.hasMore = true,
    this.loadingMore = false,
    this.browsing = false,
  });

  ReelFeedState copyWith({List<Reel>? items, String? cursor, bool? hasMore, bool? loadingMore, bool? browsing}) =>
      ReelFeedState(
        items: items ?? this.items,
        cursor: cursor,
        hasMore: hasMore ?? this.hasMore,
        loadingMore: loadingMore ?? this.loadingMore,
        browsing: browsing ?? this.browsing,
      );
}

class ReelFeedNotifier extends AutoDisposeFamilyAsyncNotifier<ReelFeedState, ReelFeedKey> {
  @override
  Future<ReelFeedState> build(ReelFeedKey key) => _page(const ReelFeedState(), first: true);

  Future<CursorPage<Reel>> _fetch(String? cursor, {required bool browsing}) {
    final k = arg;
    return switch (k.kind) {
      ReelFeedKind.forYou when browsing => ReelsService.browse(cursor: cursor),
      ReelFeedKind.forYou => ReelsService.feed(cursor: cursor),
      ReelFeedKind.following => ReelsService.following(cursor: cursor),
      ReelFeedKind.saved => ReelsService.saved(cursor: cursor),
      ReelFeedKind.recent => ReelsService.recent(cursor: cursor),
      ReelFeedKind.mine => ReelsService.mine(cursor: cursor),
      ReelFeedKind.contributor => ReelsService.contributorReels(k.contributorId!, cursor: cursor),
      ReelFeedKind.browse =>
        ReelsService.browse(crop: k.crop, topic: k.topic, q: k.query, cursor: cursor),
    };
  }

  Future<ReelFeedState> _page(ReelFeedState s, {bool first = false}) async {
    final page = await _fetch(first ? null : s.cursor, browsing: s.browsing);
    // De-duplicate by id (For you and browse can overlap).
    final seen = {for (final r in s.items) r.id};
    final fresh = page.items.where((r) => seen.add(r.id)).toList();
    final next = ReelFeedState(
      items: [...s.items, ...fresh],
      cursor: page.nextCursor,
      hasMore: page.nextCursor != null,
      browsing: s.browsing,
    );
    // The doc: when For you's next_cursor is null, continue with GET /reels/
    // from its first page. If this page brought nothing, fetch that now.
    if (arg.kind == ReelFeedKind.forYou && !s.browsing && page.nextCursor == null) {
      final browsing = ReelFeedState(items: next.items, hasMore: true, browsing: true);
      return fresh.isEmpty ? _page(browsing, first: true) : browsing;
    }
    return next;
  }

  Future<void> loadMore() async {
    final s = state.valueOrNull;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true, cursor: s.cursor));
    try {
      state = AsyncData(await _page(s));
    } catch (_) {
      // keep what we have; scrolling to the end again retries
      state = AsyncData(s.copyWith(loadingMore: false, cursor: s.cursor));
    }
  }

  /// Applies [change] to the reel with [id] wherever it is in this list.
  void patch(String id, Reel Function(Reel) change) {
    final s = state.valueOrNull;
    if (s == null) return;
    state = AsyncData(s.copyWith(
      items: [for (final r in s.items) r.id == id ? change(r) : r],
      cursor: s.cursor,
    ));
  }

  void remove(String id) {
    final s = state.valueOrNull;
    if (s == null) return;
    state = AsyncData(s.copyWith(items: s.items.where((r) => r.id != id).toList(), cursor: s.cursor));
  }

  // ── Engagement: change on screen first, then reconcile with the server ──

  Future<Object?> toggleLike(Reel reel) async {
    final liked = !reel.likedByMe;
    patch(reel.id, (r) => r.copyWith(likedByMe: liked, likeCount: (r.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 31)));
    try {
      final (now, count) = await ReelsService.setLiked(reel.id, liked);
      patch(reel.id, (r) => r.copyWith(likedByMe: now, likeCount: count));
      return null;
    } catch (e) {
      patch(reel.id, (r) => r.copyWith(likedByMe: reel.likedByMe, likeCount: reel.likeCount));
      return e;
    }
  }

  Future<Object?> toggleSave(Reel reel) async {
    final saved = !reel.savedByMe;
    patch(reel.id, (r) => r.copyWith(savedByMe: saved, saveCount: (r.saveCount + (saved ? 1 : -1)).clamp(0, 1 << 31)));
    try {
      final (now, count) = await ReelsService.setSaved(reel.id, saved);
      patch(reel.id, (r) => r.copyWith(savedByMe: now, saveCount: count));
      if (arg != ReelFeedKey.saved) ref.invalidate(reelFeedProvider(ReelFeedKey.saved));
      return null;
    } catch (e) {
      patch(reel.id, (r) => r.copyWith(savedByMe: reel.savedByMe, saveCount: reel.saveCount));
      return e;
    }
  }

  Future<void> shared(Reel reel) async {
    try {
      final count = await ReelsService.shared(reel.id);
      patch(reel.id, (r) => r.copyWith(shareCount: count));
    } catch (_) {
      // the share itself already happened; the counter is best-effort
    }
  }

  /// Saves new words and tags for my reel (live or legacy pending; not removed).
  Future<Object?> edit(
    Reel reel, {
    required String title,
    required String description,
    required List<String> cropTags,
    required List<String> topicTags,
  }) async {
    try {
      final updated = await ReelsService.update(
        reel.id,
        title: title,
        description: description,
        cropTags: cropTags,
        topicTags: topicTags,
      );
      patch(reel.id, (_) => updated);
      return null;
    } catch (e) {
      return e;
    }
  }

  Future<Object?> delete(Reel reel) async {
    try {
      await ReelsService.delete(reel.id);
      remove(reel.id);
      return null;
    } catch (e) {
      return e;
    }
  }
}

final reelFeedProvider =
    AsyncNotifierProvider.autoDispose.family<ReelFeedNotifier, ReelFeedState, ReelFeedKey>(ReelFeedNotifier.new);

/// Tag values for uploads and filters (GET /reels/tags).
final reelTagsProvider = FutureProvider<ReelTags>((ref) => ReelsService.tags());

// ── Comments ────────────────────────────────────────────────────────────

class CommentsState {
  final List<ReelComment> items;
  final String? cursor;
  final bool loadingMore;
  const CommentsState(this.items, {this.cursor, this.loadingMore = false});

  bool get hasMore => cursor != null;
}

/// Comments of a reel: top-level (parentId null, newest first) or the
/// replies to one comment (oldest first).
class CommentsNotifier extends AutoDisposeFamilyAsyncNotifier<CommentsState, (String, String?)> {
  String get _reelId => arg.$1;
  String? get _parentId => arg.$2;

  @override
  Future<CommentsState> build((String, String?) key) async {
    final page = await ReelsService.comments(key.$1, parentId: key.$2);
    return CommentsState(page.items, cursor: page.nextCursor);
  }

  Future<void> loadMore() async {
    final s = state.valueOrNull;
    if (s == null || !s.hasMore || s.loadingMore) return;
    state = AsyncData(CommentsState(s.items, cursor: s.cursor, loadingMore: true));
    try {
      final page = await ReelsService.comments(_reelId, parentId: _parentId, cursor: s.cursor);
      state = AsyncData(CommentsState([...s.items, ...page.items], cursor: page.nextCursor));
    } catch (_) {
      state = AsyncData(CommentsState(s.items, cursor: s.cursor));
    }
  }

  /// Posts a comment (or a reply when this list is a comment's replies).
  Future<Object?> post(String text) async {
    try {
      final c = await ReelsService.addComment(_reelId, text, parentId: _parentId);
      final s = state.valueOrNull ?? const CommentsState([]);
      final items = _parentId == null ? [c, ...s.items] : [...s.items, c];
      state = AsyncData(CommentsState(items, cursor: s.cursor));
      return null;
    } catch (e) {
      return e;
    }
  }

  void _patch(String id, ReelComment Function(ReelComment) change) {
    final s = state.valueOrNull;
    if (s == null) return;
    state = AsyncData(CommentsState([for (final c in s.items) c.id == id ? change(c) : c], cursor: s.cursor));
  }

  Future<void> toggleLike(ReelComment c) async {
    final liked = !c.likedByMe;
    _patch(c.id, (x) => x.copyWith(likedByMe: liked, likeCount: (x.likeCount + (liked ? 1 : -1)).clamp(0, 1 << 31)));
    try {
      final (now, count) = await ReelsService.setCommentLiked(_reelId, c.id, liked);
      _patch(c.id, (x) => x.copyWith(likedByMe: now, likeCount: count));
    } catch (_) {
      _patch(c.id, (x) => x.copyWith(likedByMe: c.likedByMe, likeCount: c.likeCount));
    }
  }

  void bumpReplies(String id) => _patch(id, (x) => x.copyWith(replyCount: x.replyCount + 1));

  Future<Object?> delete(ReelComment c) async {
    try {
      await ReelsService.deleteComment(_reelId, c.id);
      final s = state.valueOrNull;
      if (s != null) state = AsyncData(CommentsState(s.items.where((x) => x.id != c.id).toList(), cursor: s.cursor));
      return null;
    } catch (e) {
      return e;
    }
  }
}

final reelCommentsProvider =
    AsyncNotifierProvider.autoDispose.family<CommentsNotifier, CommentsState, (String, String?)>(CommentsNotifier.new);

// ── Contributors ────────────────────────────────────────────────────────

class ContributorNotifier extends AutoDisposeFamilyAsyncNotifier<ContributorProfile, String> {
  @override
  Future<ContributorProfile> build(String uid) => ReelsService.contributor(uid);

  Future<Object?> toggleFollow() async {
    final p = state.valueOrNull;
    if (p == null) return null;
    final follow = !p.isFollowing;
    state = AsyncData(p.copyWith(isFollowing: follow, followerCount: p.followerCount + (follow ? 1 : -1)));
    try {
      final (now, count) = await ReelsService.setFollowing(p.id, follow);
      state = AsyncData(p.copyWith(isFollowing: now, followerCount: count));
      ref.invalidate(reelFeedProvider(ReelFeedKey.following));
      return null;
    } catch (e) {
      state = AsyncData(p);
      return e;
    }
  }
}

final contributorProvider =
    AsyncNotifierProvider.autoDispose.family<ContributorNotifier, ContributorProfile, String>(ContributorNotifier.new);

// ── Uploading (any user) ────────────────────────────────────────────────

enum UploadPhase { idle, preparing, uploading, submitting, done, failed }

class UploadState {
  final UploadPhase phase;
  final double progress; // 0..1 while uploading
  final Object? error; // worded by describeError
  const UploadState({this.phase = UploadPhase.idle, this.progress = 0, this.error});

  bool get busy => phase == UploadPhase.preparing || phase == UploadPhase.uploading || phase == UploadPhase.submitting;
}

/// Signature → direct upload to Cloudinary → submit for review.
class ReelUploadNotifier extends AutoDisposeNotifier<UploadState> {
  @override
  UploadState build() => const UploadState();

  Future<bool> upload({
    required File video,
    required String title,
    String? description,
    required List<String> cropTags,
    required List<String> topicTags,
  }) async {
    state = const UploadState(phase: UploadPhase.preparing);
    try {
      final sig = await ReelsService.uploadSignature();
      final size = await video.length();
      if (size > sig.maxBytes) {
        state = UploadState(
          phase: UploadPhase.failed,
          error: AppError(title: tr('err_t_cannot'), message: tr('reel_err_size')),
        );
        return false;
      }
      state = const UploadState(phase: UploadPhase.uploading);
      await ReelsService.uploadVideo(sig, video, onProgress: (p) {
        state = UploadState(phase: UploadPhase.uploading, progress: p);
      });
      state = const UploadState(phase: UploadPhase.submitting, progress: 1);
      await ReelsService.create(
        publicId: sig.publicId,
        title: title,
        description: description,
        cropTags: cropTags,
        topicTags: topicTags,
      );
      state = const UploadState(phase: UploadPhase.done, progress: 1);
      ref.invalidate(reelFeedProvider(ReelFeedKey.mine));
      return true;
    } catch (e) {
      state = UploadState(phase: UploadPhase.failed, error: e);
      return false;
    }
  }
}

final reelUploadProvider = AutoDisposeNotifierProvider<ReelUploadNotifier, UploadState>(ReelUploadNotifier.new);
