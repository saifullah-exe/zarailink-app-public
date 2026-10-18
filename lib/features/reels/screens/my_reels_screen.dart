import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/reel_models.dart';
import '../providers/reels_providers.dart';
import '../services/reels_service.dart';
import '../widgets/reel_common.dart';
import 'reel_grid_screen.dart';
import 'upload_reel_screen.dart';

/// My own videos with their review state, and the way to add one.
class MyReelsScreen extends ConsumerWidget {
  const MyReelsScreen({super.key});

  static (String, ZTone) statusOf(BuildContext context, String? status) => switch (status) {
        // Reels are live at upload; pending_review only on older uploads.
        'pending_review' => (context.tr('reel_st_pending'), ZTone.warn),
        'rejected' => (context.tr('reel_st_rejected'), ZTone.bad),
        _ => (context.tr('reel_st_active'), ZTone.good),
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ZScaffold(
      title: context.tr('reels_my_videos'),
      bottomBar: ZBottomBar(
        children: [
          ZButton(
            label: context.tr('reels_upload'),
            icon: ZIcons.upload,
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const UploadReelScreen())),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.only(top: 8.h),
        child: ReelGrid(
          feed: ReelFeedKey.mine,
          emptyText: context.tr('reels_mine_empty'),
          badgeOf: (r) {
            final (label, tone) = statusOf(context, r.status);
            return ZStatusPill(label: label, tone: tone);
          },
          onTap: (context, r, i) => showZSheet<void>(context, builder: (_) => _MyReelSheet(reel: r, index: i)),
        ),
      ),
    );
  }
}

final _analyticsProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>((ref, id) => ReelsService.analytics(id));

/// One of my reels: its state (and why it was rejected), its numbers,
/// play, edit (until an admin removes it) and delete.
class _MyReelSheet extends ConsumerWidget {
  final Reel reel;
  final int index;
  const _MyReelSheet({required this.reel, required this.index});

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showZConfirm(
      context,
      title: context.tr('reel_delete_q'),
      message: context.tr('reel_delete_body'),
      confirmLabel: context.tr('delete'),
      destructive: true,
    );
    if (!ok || !context.mounted) return;
    final err = await ref.read(reelFeedProvider(ReelFeedKey.mine).notifier).delete(reel);
    if (!context.mounted) return;
    if (err != null) {
      showZErrorDialog(context, err);
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (label, tone) = MyReelsScreen.statusOf(context, reel.status);
    final active = reel.status == 'active';
    final stats = active ? ref.watch(_analyticsProvider(reel.id)).valueOrNull : null;
    String pct(dynamic v) {
      final n = (v as num?)?.toDouble();
      if (n == null) return '–';
      // completion_rate may come as 0..1 or 0..100
      return '${(n <= 1 ? n * 100 : n).round()}%';
    }

    return ZPage(
      padding: EdgeInsets.only(bottom: 20.h),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(reel.title, style: ZType.h3, textDirection: textDirOf(reel.title))),
                ZStatusPill(label: label, tone: tone),
              ],
            ),
            if (reel.status == 'rejected' && (reel.rejectionReason?.isNotEmpty ?? false)) ...[
              Gap(10.h),
              ZBanner(tone: ZTone.bad, message: context.tr('reel_rejected_why', {'reason': reel.rejectionReason!})),
            ],
            if (reel.status == 'pending_review') ...[
              Gap(10.h),
              ZBanner(tone: ZTone.warn, icon: ZIcons.waiting, message: context.tr('reel_pending_note')),
            ],
            if (active) ...[
              Gap(14.h),
              ZPanel(
                padding: EdgeInsets.all(14.w),
                child: stats == null
                    ? const Center(child: ZDots())
                    : Row(
                        children: [
                          Expanded(child: ZStat(value: compactCount((stats['unique_viewers'] as num?)?.toInt() ?? 0), label: context.tr('reel_viewers'))),
                          Expanded(child: ZStat(value: pct(stats['avg_watch_pct']), label: context.tr('reel_avg_watch'))),
                          Expanded(child: ZStat(value: pct(stats['completion_rate']), label: context.tr('reel_completed'))),
                        ],
                      ),
              ),
              Gap(8.h),
              Text(
                '${compactCount(reel.likeCount)} ${context.tr('reels_likes')} · '
                '${compactCount(reel.commentCount)} ${context.tr('reel_comments')} · '
                '${compactCount(reel.shareCount)} ${context.tr('reel_shares')}',
                style: ZType.caption,
              ),
            ],
            Gap(16.h),
            if (reel.status != 'rejected') ...[
              ZButton.tonal(
                label: context.tr('reel_edit'),
                icon: ZIcons.edit,
                height: 46,
                onPressed: () {
                  final nav = Navigator.of(context);
                  nav.pop();
                  nav.push(MaterialPageRoute(builder: (_) => UploadReelScreen(reel: reel)));
                },
              ),
              Gap(10.h),
            ],
            Row(
              children: [
                Expanded(
                  child: ZButton.secondary(
                    label: context.tr('delete'),
                    icon: ZIcons.delete,
                    height: 46,
                    onPressed: () => _delete(context, ref),
                  ),
                ),
                Gap(10.w),
                Expanded(
                  child: ZButton(
                    label: context.tr('reel_play'),
                    icon: ZIcons.play,
                    height: 46,
                    onPressed: reel.playbackUrl == null
                        ? null
                        : () {
                            Navigator.pop(context);
                            openReelPlayer(context, ReelFeedKey.mine, index);
                          },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
