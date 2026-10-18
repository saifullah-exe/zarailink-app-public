import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../providers/reels_providers.dart';
import '../widgets/reel_viewer.dart';
import 'my_reels_screen.dart';
import 'reel_explore_screen.dart';
import 'reel_grid_screen.dart';
import 'upload_reel_screen.dart';

/// ZaraiReels tab: short farming videos, "For you" and "Following", with
/// explore, saved and my uploads (anyone can upload) at the top.
class ReelsScreen extends ConsumerStatefulWidget {
  /// The tab is showing; videos play only then.
  final bool active;
  const ReelsScreen({super.key, this.active = true});

  @override
  ConsumerState<ReelsScreen> createState() => _ReelsScreenState();
}

class _ReelsScreenState extends ConsumerState<ReelsScreen> {
  ReelFeedKey _feed = ReelFeedKey.forYou;

  /// Nothing loads until the tab is first opened.
  bool _opened = false;

  void _push(Widget screen) => Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  /// The + button: upload a new video, or see the ones already uploaded.
  void _create() {
    showZSheet<void>(
      context,
      builder: (ctx) => ZPage(
        padding: EdgeInsets.only(bottom: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ZMenuTile(
              icon: ZIcons.upload,
              title: context.tr('reels_upload'),
              onTap: () {
                Navigator.pop(ctx);
                _push(const UploadReelScreen());
              },
            ),
            ZMenuTile(
              icon: ZIcons.video,
              title: context.tr('reels_my_videos'),
              onTap: () {
                Navigator.pop(ctx);
                _push(const MyReelsScreen());
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.active) _opened = true;
    if (!_opened) return const ColoredBox(color: Colors.black);
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      // Expand: the IndexedStack passes loose constraints, and without this an
      // error or empty message shrinks to a strip under the top bar.
      child: Stack(
        fit: StackFit.expand,
        children: [
          ReelViewer(
            key: ValueKey(_feed),
            feed: _feed,
            active: widget.active,
            empty: _feed == ReelFeedKey.following
                ? ReelsEmptyMessage(
                    text: context.tr('reels_following_empty'),
                    action: context.tr('reels_explore'),
                    onAction: () => _push(const ReelExploreScreen()),
                  )
                : null,
          ),
          Positioned(
            top: top + 6.h,
            left: 0,
            right: 0,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8.w),
              child: Row(
                children: [
                  _FeedTab(
                    label: context.tr('reels_for_you'),
                    selected: _feed == ReelFeedKey.forYou,
                    onTap: () => setState(() => _feed = ReelFeedKey.forYou),
                  ),
                  _FeedTab(
                    label: context.tr('reels_following'),
                    selected: _feed == ReelFeedKey.following,
                    onTap: () => setState(() => _feed = ReelFeedKey.following),
                  ),
                  const Spacer(),
                  _TopIcon(icon: ZIcons.search, tooltip: context.tr('reels_explore'), onTap: () => _push(const ReelExploreScreen())),
                  _TopIcon(
                    icon: ZIcons.save,
                    tooltip: context.tr('reels_saved'),
                    onTap: () => _push(ReelGridScreen(
                      title: context.tr('reels_saved'),
                      feed: ReelFeedKey.saved,
                      emptyText: context.tr('reels_saved_empty'),
                    )),
                  ),
                  Gap(4.w),
                  IconButton.filled(
                    tooltip: context.tr('reels_upload'),
                    onPressed: _create,
                    style: IconButton.styleFrom(
                      backgroundColor: ZaraiColors.sarson,
                      foregroundColor: ZaraiColors.sarsonInk,
                    ),
                    icon: Icon(ZIcons.add, size: 22.sp),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _FeedTab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: ZType.label.copyWith(
                  color: selected ? Colors.white : Colors.white70,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  shadows: const [Shadow(color: Color(0x88000000), blurRadius: 6)],
                ),
              ),
              Gap(2.h),
              AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 2.5,
                width: selected ? 22.w : 0,
                decoration: BoxDecoration(color: ZaraiColors.sarson, borderRadius: BorderRadius.circular(2)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopIcon extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  const _TopIcon({required this.icon, required this.tooltip, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(backgroundColor: const Color(0x33000000)),
      icon: Icon(icon, size: 22.sp, color: Colors.white),
    );
  }
}
