import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/reel_models.dart';
import '../providers/reels_providers.dart';
import '../widgets/reel_common.dart';
import '../widgets/reel_viewer.dart';

/// Opens [feed] full-screen at [index].
void openReelPlayer(BuildContext context, ReelFeedKey feed, int index) {
  Navigator.push(context, MaterialPageRoute(builder: (_) => ReelPlayerScreen(feed: feed, initialIndex: index)));
}

/// Reels of one list, full-screen, swiping up for the next.
class ReelPlayerScreen extends StatelessWidget {
  final ReelFeedKey feed;
  final int initialIndex;
  const ReelPlayerScreen({super.key, required this.feed, this.initialIndex = 0});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(
          children: [
            ReelViewer(feed: feed, initialIndex: initialIndex),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 6.h,
              left: 8.w,
              child: IconButton(
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: () => Navigator.maybePop(context),
                style: IconButton.styleFrom(backgroundColor: const Color(0x33000000)),
                icon: Icon(ZIcons.back(context), size: 22.sp, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Thumbnails of one list in a grid, loading more at the end. [header]
/// scrolls with the grid.
class ReelGrid extends ConsumerWidget {
  final ReelFeedKey feed;
  final String emptyText;
  final Widget? header;
  final Widget? Function(Reel)? badgeOf;

  /// Tap on a tile; defaults to playing the list from that reel.
  final void Function(BuildContext, Reel, int)? onTap;

  const ReelGrid({super.key, required this.feed, required this.emptyText, this.header, this.badgeOf, this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(reelFeedProvider(feed));
    return LayoutBuilder(
      builder: (context, box) {
        final side = ZBreakpoints.sidePadding(box.maxWidth, maxWidth: 900);
        final cols = ZBreakpoints.columns(box.maxWidth - side * 2, minTileWidth: 110, max: 5);
        final body = async.when<List<Widget>>(
          skipLoadingOnRefresh: true,
          loading: () => [
            const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator())),
          ],
          error: (_, _) => [
            SliverToBoxAdapter(
              child: ZErrorState(message: context.tr('load_failed'), onRetry: () => ref.invalidate(reelFeedProvider(feed))),
            ),
          ],
          data: (s) => s.items.isEmpty
              ? [SliverToBoxAdapter(child: ZEmptyState(icon: ZIcons.reels, title: emptyText))]
              : [
                  SliverPadding(
                    padding: EdgeInsets.symmetric(horizontal: side),
                    sliver: SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                        childAspectRatio: 9 / 14,
                      ),
                      itemCount: s.items.length,
                      itemBuilder: (context, i) {
                        final r = s.items[i];
                        return ReelTile(
                          reel: r,
                          badge: badgeOf?.call(r),
                          onTap: () => onTap != null ? onTap!(context, r, i) : openReelPlayer(context, feed, i),
                        );
                      },
                    ),
                  ),
                  if (s.hasMore)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.all(16.w),
                        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      ),
                    ),
                ],
        );
        return NotificationListener<ScrollNotification>(
          onNotification: (n) {
            if (n.metrics.pixels > n.metrics.maxScrollExtent - 300) {
              ref.read(reelFeedProvider(feed).notifier).loadMore();
            }
            return false;
          },
          child: RefreshIndicator(
            onRefresh: () => ref.refresh(reelFeedProvider(feed).future),
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                if (header != null) SliverToBoxAdapter(child: header!),
                ...body,
                SliverToBoxAdapter(child: Gap(24.h)),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// A titled page with one grid (saved, recently watched).
class ReelGridScreen extends StatelessWidget {
  final String title;
  final ReelFeedKey feed;
  final String emptyText;
  const ReelGridScreen({super.key, required this.title, required this.feed, required this.emptyText});

  @override
  Widget build(BuildContext context) {
    return ZScaffold(
      title: title,
      body: Padding(
        padding: EdgeInsets.only(top: 8.h),
        child: ReelGrid(feed: feed, emptyText: emptyText),
      ),
    );
  }
}
