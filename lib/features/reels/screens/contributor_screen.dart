import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/storage_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/reel_models.dart';
import '../providers/reels_providers.dart';
import '../widgets/reel_common.dart';
import 'reel_grid_screen.dart';

/// A farmer or expert who posts reels: who they are, follow, their videos.
class ContributorScreen extends ConsumerWidget {
  final String contributorId;
  const ContributorScreen({super.key, required this.contributorId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(contributorProvider(contributorId));
    return ZScaffold(
      title: profile.valueOrNull?.fullName ?? '',
      body: ZAsyncView<ContributorProfile>(
        value: profile,
        loading: const Center(child: CircularProgressIndicator()),
        onRetry: () => ref.invalidate(contributorProvider(contributorId)),
        data: (p) => ReelGrid(
          feed: ReelFeedKey(ReelFeedKind.contributor, contributorId: contributorId),
          emptyText: context.tr('reels_none_yet'),
          header: _Header(profile: p),
        ),
      ),
    );
  }
}

class _Header extends ConsumerStatefulWidget {
  final ContributorProfile profile;
  const _Header({required this.profile});

  @override
  ConsumerState<_Header> createState() => _HeaderState();
}

class _HeaderState extends ConsumerState<_Header> {
  String? _myId;

  @override
  void initState() {
    super.initState();
    StorageService.instance.getUserId().then((id) {
      if (mounted) setState(() => _myId = id);
    });
  }

  Future<void> _follow() async {
    final err = await ref.read(contributorProvider(widget.profile.id).notifier).toggleFollow();
    if (err != null && mounted) showZSnack(context, err, tone: ZTone.bad);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.profile;
    final me = _myId != null && _myId == p.id;
    return ZPage(
      maxWidth: 900,
      padding: EdgeInsets.only(top: 8.h, bottom: 16.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ReelAvatar(author: ReelAuthor(id: p.id, fullName: p.fullName, photoUrl: p.photoUrl, isVerified: p.isVerified), size: 72),
              Gap(16.w),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    ZStat(value: compactCount(p.reelCount), label: context.tr('reels_videos')),
                    ZStat(value: compactCount(p.followerCount), label: context.tr('reels_followers')),
                    ZStat(value: compactCount(p.totalLikes), label: context.tr('reels_likes')),
                  ],
                ),
              ),
            ],
          ),
          Gap(10.h),
          AuthorName(
            author: ReelAuthor(id: p.id, fullName: p.fullName, isVerified: p.isVerified),
            style: ZType.h3,
          ),
          if (p.bio?.trim().isNotEmpty ?? false) ...[
            Gap(4.h),
            Text(p.bio!, textDirection: textDirOf(p.bio), style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
          ],
          if (!me) ...[
            Gap(12.h),
            p.isFollowing
                ? ZButton.secondary(label: context.tr('reels_following_btn'), icon: ZIcons.following, height: 44, onPressed: _follow)
                : ZButton(label: context.tr('reels_follow'), icon: ZIcons.follow, height: 44, onPressed: _follow),
          ],
        ],
      ),
    );
  }
}
