// ZaraiReels data, as /api/v1/reels returns it.

/// Who made a reel or wrote a comment.
class ReelAuthor {
  final String id;
  final String fullName;
  final String? photoUrl;
  final bool isVerified;
  const ReelAuthor({required this.id, required this.fullName, this.photoUrl, this.isVerified = false});

  factory ReelAuthor.fromJson(Map<String, dynamic>? j) => ReelAuthor(
        id: j?['id'] as String? ?? '',
        fullName: j?['full_name'] as String? ?? '',
        photoUrl: j?['profile_photo_url'] as String?,
        isVerified: j?['is_verified'] as bool? ?? false,
      );
}

/// A reel in a feed (ReelCard), plus the owner-only fields when it is mine
/// (ReelOwnerView: status, rejection reason).
class Reel {
  final String id;
  final String title;
  final String? description;
  final String? playbackUrl; // 480p MP4, plays everywhere
  final String? hlsUrl; // adaptive .m3u8
  final String? thumbnailUrl;
  final double? durationSec;
  final List<String> cropTags;
  final List<String> topicTags;
  final int likeCount, saveCount, shareCount, commentCount, viewCount;
  final String createdAt;
  final ReelAuthor contributor;
  final bool likedByMe, savedByMe;

  // Owner view only
  final String? status; // active | rejected (removed by an admin) | pending_review (legacy)
  final String? rejectionReason;

  const Reel({
    required this.id,
    required this.title,
    this.description,
    this.playbackUrl,
    this.hlsUrl,
    this.thumbnailUrl,
    this.durationSec,
    this.cropTags = const [],
    this.topicTags = const [],
    this.likeCount = 0,
    this.saveCount = 0,
    this.shareCount = 0,
    this.commentCount = 0,
    this.viewCount = 0,
    this.createdAt = '',
    required this.contributor,
    this.likedByMe = false,
    this.savedByMe = false,
    this.status,
    this.rejectionReason,
  });

  static List<String> _strings(dynamic v) => (v as List?)?.map((e) => e.toString()).toList() ?? const [];

  factory Reel.fromJson(Map<String, dynamic> j) => Reel(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        description: j['description'] as String?,
        playbackUrl: j['playback_url'] as String? ?? j['video_url'] as String?,
        hlsUrl: j['hls_url'] as String?,
        thumbnailUrl: j['thumbnail_url'] as String?,
        durationSec: (j['duration_sec'] as num?)?.toDouble(),
        cropTags: _strings(j['crop_tags']),
        topicTags: _strings(j['topic_tags']),
        likeCount: (j['like_count'] as num?)?.toInt() ?? 0,
        saveCount: (j['save_count'] as num?)?.toInt() ?? 0,
        shareCount: (j['share_count'] as num?)?.toInt() ?? 0,
        commentCount: (j['comment_count'] as num?)?.toInt() ?? 0,
        viewCount: (j['view_count'] as num?)?.toInt() ?? 0,
        createdAt: j['created_at'] as String? ?? '',
        contributor: ReelAuthor.fromJson(j['contributor'] as Map<String, dynamic>?),
        likedByMe: j['liked_by_me'] as bool? ?? false,
        savedByMe: j['saved_by_me'] as bool? ?? false,
        status: j['status'] as String?,
        rejectionReason: j['rejection_reason'] as String?,
      );

  Reel copyWith({
    int? likeCount,
    int? saveCount,
    int? shareCount,
    int? commentCount,
    bool? likedByMe,
    bool? savedByMe,
  }) =>
      Reel(
        id: id,
        title: title,
        description: description,
        playbackUrl: playbackUrl,
        hlsUrl: hlsUrl,
        thumbnailUrl: thumbnailUrl,
        durationSec: durationSec,
        cropTags: cropTags,
        topicTags: topicTags,
        likeCount: likeCount ?? this.likeCount,
        saveCount: saveCount ?? this.saveCount,
        shareCount: shareCount ?? this.shareCount,
        commentCount: commentCount ?? this.commentCount,
        viewCount: viewCount,
        createdAt: createdAt,
        contributor: contributor,
        likedByMe: likedByMe ?? this.likedByMe,
        savedByMe: savedByMe ?? this.savedByMe,
        status: status,
        rejectionReason: rejectionReason,
      );

  List<String> get allTags => [...cropTags, ...topicTags];
}

class ReelComment {
  final String id;
  final String reelId;
  final String? parentId;
  final String text;
  final String createdAt;
  final ReelAuthor author;
  final int replyCount;
  final int likeCount;
  final bool likedByMe;

  const ReelComment({
    required this.id,
    required this.reelId,
    this.parentId,
    required this.text,
    required this.createdAt,
    required this.author,
    this.replyCount = 0,
    this.likeCount = 0,
    this.likedByMe = false,
  });

  factory ReelComment.fromJson(Map<String, dynamic> j) => ReelComment(
        id: j['id'] as String,
        reelId: j['reel_id'] as String? ?? '',
        parentId: j['parent_comment_id'] as String?,
        text: j['text_content'] as String? ?? '',
        createdAt: j['created_at'] as String? ?? '',
        author: ReelAuthor.fromJson(j['author'] as Map<String, dynamic>?),
        replyCount: (j['reply_count'] as num?)?.toInt() ?? 0,
        likeCount: (j['like_count'] as num?)?.toInt() ?? 0,
        likedByMe: j['liked_by_me'] as bool? ?? false,
      );

  ReelComment copyWith({int? likeCount, bool? likedByMe, int? replyCount}) => ReelComment(
        id: id,
        reelId: reelId,
        parentId: parentId,
        text: text,
        createdAt: createdAt,
        author: author,
        replyCount: replyCount ?? this.replyCount,
        likeCount: likeCount ?? this.likeCount,
        likedByMe: likedByMe ?? this.likedByMe,
      );
}

/// GET /reels/contributors/{uid}
class ContributorProfile {
  final String id;
  final String fullName;
  final String? photoUrl;
  final bool isVerified;
  final String? bio;
  final int reelCount, totalLikes, followerCount;
  final bool isFollowing;

  const ContributorProfile({
    required this.id,
    required this.fullName,
    this.photoUrl,
    this.isVerified = false,
    this.bio,
    this.reelCount = 0,
    this.totalLikes = 0,
    this.followerCount = 0,
    this.isFollowing = false,
  });

  factory ContributorProfile.fromJson(Map<String, dynamic> j) => ContributorProfile(
        id: j['id'] as String,
        fullName: j['full_name'] as String? ?? '',
        photoUrl: j['profile_photo_url'] as String?,
        isVerified: j['is_verified'] as bool? ?? false,
        bio: j['bio'] as String?,
        reelCount: (j['reel_count'] as num?)?.toInt() ?? 0,
        totalLikes: (j['total_likes'] as num?)?.toInt() ?? 0,
        followerCount: (j['follower_count'] as num?)?.toInt() ?? 0,
        isFollowing: j['is_following'] as bool? ?? false,
      );

  ContributorProfile copyWith({bool? isFollowing, int? followerCount}) => ContributorProfile(
        id: id,
        fullName: fullName,
        photoUrl: photoUrl,
        isVerified: isVerified,
        bio: bio,
        reelCount: reelCount,
        totalLikes: totalLikes,
        followerCount: followerCount ?? this.followerCount,
        isFollowing: isFollowing ?? this.isFollowing,
      );
}

/// One page of a cursor-paginated list.
class CursorPage<T> {
  final List<T> items;
  final String? nextCursor;
  const CursorPage(this.items, this.nextCursor);
}

/// GET /reels/tags: allowed tag values for uploads and filters.
class ReelTags {
  final List<String> cropTags;
  final List<String> topicTags;
  final String diseasePrefix;
  const ReelTags({this.cropTags = const [], this.topicTags = const [], this.diseasePrefix = 'disease:'});

  factory ReelTags.fromJson(Map<String, dynamic> j) => ReelTags(
        cropTags: Reel._strings(j['crop_tags']),
        topicTags: Reel._strings(j['topic_tags']),
        diseasePrefix: j['disease_tag_prefix'] as String? ?? 'disease:',
      );
}

/// POST /reels/upload-signature: where and how to upload straight to Cloudinary.
class UploadSignature {
  final String uploadUrl;
  final Map<String, String> fields;
  final int maxBytes;
  final int maxDurationSec;
  const UploadSignature({required this.uploadUrl, required this.fields, required this.maxBytes, required this.maxDurationSec});

  factory UploadSignature.fromJson(Map<String, dynamic> j) => UploadSignature(
        uploadUrl: j['upload_url'] as String,
        fields: ((j['fields'] as Map?) ?? {}).map((k, v) => MapEntry(k.toString(), v.toString())),
        maxBytes: (j['max_bytes'] as num?)?.toInt() ?? 50 * 1024 * 1024,
        maxDurationSec: (j['max_duration_sec'] as num?)?.toInt() ?? 180,
      );

  String get publicId => fields['public_id'] ?? '';
}
