import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/voice/intent_router.dart';
import 'package:zarailink_app/features/reels/models/reel_models.dart';
import 'package:zarailink_app/features/reels/providers/reels_providers.dart';
import 'package:zarailink_app/features/reels/widgets/reel_common.dart';

// Shapes follow docs/backend/01-api-reference-full.md §11 (ReelCard, ReelOwnerView, Comment).
void main() {
  final card = {
    'id': 'r1',
    'title': 'Leaf rust in wheat',
    'description': 'How to spot it',
    'playback_url': 'https://res.cloudinary.com/x/video/upload/r1.mp4',
    'hls_url': 'https://res.cloudinary.com/x/video/upload/r1.m3u8',
    'thumbnail_url': 'https://res.cloudinary.com/x/r1.jpg',
    'duration_sec': 42.5,
    'crop_tags': ['wheat'],
    'topic_tags': ['disease:leaf_rust'],
    'like_count': 1200,
    'save_count': 3,
    'share_count': 1,
    'comment_count': 4,
    'view_count': 15000,
    'created_at': '2026-10-17T07:47:08.345',
    'contributor': {'id': 'c1', 'full_name': 'Dr. Amna', 'profile_photo_url': null, 'is_verified': true},
    'liked_by_me': true,
    'saved_by_me': false,
  };

  test('ReelCard parses', () {
    final r = Reel.fromJson(card);
    expect(r.hlsUrl, endsWith('.m3u8'));
    expect(r.contributor.isVerified, isTrue);
    expect(r.allTags, ['wheat', 'disease:leaf_rust']);
    expect(r.likedByMe, isTrue);
    expect(r.status, isNull);
  });

  test('ReelOwnerView keeps status and reason, falls back to video_url', () {
    final r = Reel.fromJson({
      ...card,
      'playback_url': null,
      'video_url': 'https://orig.mp4',
      'status': 'rejected',
      'rejection_reason': 'Blurry',
    });
    expect(r.status, 'rejected');
    expect(r.rejectionReason, 'Blurry');
    expect(r.playbackUrl, 'https://orig.mp4');
  });

  test('copyWith changes only engagement', () {
    final r = Reel.fromJson(card).copyWith(likedByMe: false, likeCount: 1199);
    expect(r.likedByMe, isFalse);
    expect(r.likeCount, 1199);
    expect(r.title, 'Leaf rust in wheat');
  });

  test('upload signature exposes public_id from fields', () {
    final s = UploadSignature.fromJson({
      'upload_url': 'https://api.cloudinary.com/v1_1/x/video/upload',
      'fields': {'public_id': 'reels/abc', 'signature': 'sig', 'timestamp': 123},
      'max_bytes': 52428800,
      'max_duration_sec': 180,
    });
    expect(s.publicId, 'reels/abc');
    expect(s.fields['timestamp'], '123');
  });

  test('feed keys compare by value', () {
    expect(const ReelFeedKey(ReelFeedKind.browse, crop: 'wheat'), const ReelFeedKey(ReelFeedKind.browse, crop: 'wheat'));
    expect(const ReelFeedKey(ReelFeedKind.browse, crop: 'wheat') == const ReelFeedKey(ReelFeedKind.browse, crop: 'rice'), isFalse);
    expect(ReelFeedKey.forYou == ReelFeedKey.following, isFalse);
  });

  test('counts and timestamps', () {
    expect(compactCount(999), '999');
    expect(compactCount(1200), '1.2K');
    expect(compactCount(15000), '15K');
    expect(compactCount(2500000), '2.5M');
    // API timestamps are UTC without a zone
    expect(parseUtc('2026-10-17T07:47:08.345')!.toUtc().hour, 7);
    expect(parseUtc('2026-10-17T07:47:08Z')!.toUtc().hour, 7);
    expect(parseUtc(''), isNull);
  });

  test('saying "reels" or "video" opens the reels tab', () {
    expect(matchIntent('ریلز دکھاؤ'), VoiceIntent.reels);
    expect(matchIntent('ویڈیو'), VoiceIntent.reels);
    expect(matchIntent('open reels'), VoiceIntent.reels);
    // existing intents are unaffected
    expect(matchIntent('گندم کا ریٹ'), VoiceIntent.insights);
    expect(matchIntent('مدد'), VoiceIntent.aiHelp);
  });
}
