import 'dart:async';
import 'dart:io' show Platform;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/reel_models.dart';
import '../providers/reels_providers.dart';
import '../screens/contributor_screen.dart';
import '../services/reel_cache.dart';
import '../services/reels_service.dart';
import 'comments_sheet.dart';
import 'reel_common.dart';
import '../../../core/errors/app_error.dart';

/// Lets reels pause when another page is pushed over them. Registered on
/// the app's MaterialApp.
final reelsRouteObserver = RouteObserver<PageRoute<dynamic>>();

/// One reel's video: plays the MP4 from the phone when [ReelCache] already
/// downloaded it; otherwise streams, adaptive HLS first (Android/iOS), then
/// the 480p MP4 that plays everywhere.
class _ReelVideo {
  final Reel reel;
  VideoPlayerController? controller;
  bool failed = false;
  bool _disposed = false;
  late final Future<void> ready = _init();

  _ReelVideo(this.reel);

  List<(String, bool)> get _sources {
    final hlsOk = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    return [
      if (hlsOk && (reel.hlsUrl?.isNotEmpty ?? false)) (reel.hlsUrl!, true),
      if (reel.playbackUrl?.isNotEmpty ?? false) (reel.playbackUrl!, false),
    ];
  }

  Future<void> _init() async {
    final mp4 = reel.playbackUrl;
    final cached = mp4 == null ? null : await ReelCache.instance.file(mp4);
    if (cached != null && await _open(VideoPlayerController.file(cached))) return;
    for (final (url, hls) in _sources) {
      if (_disposed) return;
      final c = VideoPlayerController.networkUrl(Uri.parse(url), formatHint: hls ? VideoFormat.hls : null);
      if (await _open(c)) return;
    }
    if (!_disposed) failed = true;
  }

  /// Initialises [c] and keeps it. False (and [c] disposed) if it cannot
  /// play, so the next source is tried; true also when this reel was
  /// disposed meanwhile, as there is nothing left to try.
  Future<bool> _open(VideoPlayerController c) async {
    if (_disposed) {
      await c.dispose();
      return true;
    }
    try {
      await c.initialize();
      await c.setLooping(true);
      if (_disposed) {
        await c.dispose();
        return true;
      }
      controller = c;
      return true;
    } catch (_) {
      await c.dispose();
      return false;
    }
  }

  void dispose() {
    _disposed = true;
    controller?.dispose();
    controller = null;
  }
}

/// Full-screen vertical reels from one feed. Plays only the reel on screen,
/// and only while [active] (its tab is showing), no page covers it and the
/// app is in the foreground.
class ReelViewer extends ConsumerStatefulWidget {
  final ReelFeedKey feed;
  final int initialIndex;
  final bool active;

  /// Shown when the feed has no reels.
  final Widget? empty;

  const ReelViewer({
    super.key,
    required this.feed,
    this.initialIndex = 0,
    this.active = true,
    this.empty,
  });

  @override
  ConsumerState<ReelViewer> createState() => _ReelViewerState();
}

class _ReelViewerState extends ConsumerState<ReelViewer> with WidgetsBindingObserver, RouteAware {
  late final PageController _pages = PageController(initialPage: widget.initialIndex);
  final _videos = <int, _ReelVideo>{};
  late int _current = widget.initialIndex;
  bool _userPaused = false;
  bool _covered = false;
  bool _backgrounded = false;

  // Watch tracking: furthest point reached per reel, reported once.
  final _watched = <String, double>{};
  final _reported = <String>{};

  ReelFeedNotifier get _feed => ref.read(reelFeedProvider(widget.feed).notifier);

  bool get _shouldPlay => widget.active && !_covered && !_backgrounded && !_userPaused;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route is PageRoute) reelsRouteObserver.subscribe(this, route);
  }

  @override
  void didUpdateWidget(ReelViewer old) {
    super.didUpdateWidget(old);
    if (old.active != widget.active) {
      if (!widget.active) _report(_current);
      if (widget.active) _retryIfFailed();
      _sync();
    }
  }

  /// Back on a feed that failed (often no internet after the phone slept):
  /// try again instead of leaving the error up.
  void _retryIfFailed() {
    final async = ref.read(reelFeedProvider(widget.feed));
    if (async.hasError && !async.isLoading) ref.invalidate(reelFeedProvider(widget.feed));
  }

  @override
  void dispose() {
    _report(_current);
    reelsRouteObserver.unsubscribe(this);
    WidgetsBinding.instance.removeObserver(this);
    for (final v in _videos.values) {
      v.dispose();
    }
    _pages.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _backgrounded = state != AppLifecycleState.resumed;
    if (!_backgrounded && widget.active) _retryIfFailed();
    _sync();
  }

  @override
  void didPushNext() {
    _covered = true;
    _sync();
  }

  @override
  void didPopNext() {
    _covered = false;
    _sync();
  }

  /// Keeps controllers for the reel on screen and its neighbours only.
  /// When the tab is hidden all players are released (budget phones have
  /// few video decoders); they are rebuilt on return.
  void _prepare(List<Reel> reels, {bool hasMore = false}) {
    var removed = false;
    for (final i in _videos.keys.toList()) {
      final far = (i - _current).abs() > 1 || i >= reels.length || _videos[i]!.reel.id != reels[i].id;
      if (far || !widget.active) {
        _videos.remove(i)!.dispose();
        removed = true;
      }
    }
    // Pages must stop showing a disposed player.
    if (removed && mounted) setState(() {});
    if (!widget.active) {
      ReelCache.instance.prefetch(const []); // tab hidden: stop queued downloads
      return;
    }
    for (final i in [_current, _current + 1, _current - 1]) {
      if (i < 0 || i >= reels.length || _videos.containsKey(i)) continue;
      final v = _ReelVideo(reels[i]);
      _videos[i] = v;
      v.ready.then((_) {
        if (!mounted) return;
        v.controller?.addListener(() => _track(v));
        setState(() {});
        _sync();
      });
    }
    // Beyond the three live players, download the next ReelCache.ahead reels
    // to the phone, and fetch the next page early so there are enough.
    // A page pushed over this one (another viewer) owns the downloads.
    if (_covered) return;
    final from = _current + 2;
    ReelCache.instance.prefetch([
      for (var i = from; i < reels.length && i < from + ReelCache.ahead; i++)
        if (reels[i].playbackUrl != null) reels[i].playbackUrl!,
    ]);
    if (hasMore && reels.length - _current <= ReelCache.ahead + 2) _feed.loadMore();
  }

  void _sync() {
    for (final e in _videos.entries) {
      final c = e.value.controller;
      if (c == null || !c.value.isInitialized) continue;
      if (e.key == _current && _shouldPlay) {
        if (!c.value.isPlaying) c.play();
      } else if (c.value.isPlaying) {
        c.pause();
      }
    }
  }

  void _track(_ReelVideo v) {
    final c = v.controller;
    if (c == null) return;
    final total = c.value.duration.inMilliseconds;
    if (total <= 0) return;
    final pct = c.value.position.inMilliseconds / total * 100;
    final prev = _watched[v.reel.id] ?? 0;
    // A jump back to the start after the end means it looped: watched fully.
    _watched[v.reel.id] = prev > 90 && pct < 10 ? 100 : (pct > prev ? pct : prev);
  }

  void _report(int index) {
    final v = _videos[index];
    if (v == null || _reported.contains(v.reel.id)) return;
    final pct = _watched[v.reel.id];
    if (pct == null || pct <= 0) return;
    _reported.add(v.reel.id);
    unawaited(ReelsService.view(v.reel.id, pct).catchError((_) {}));
  }

  void _onPage(int i, List<Reel> reels, bool hasMore) {
    _report(_current);
    setState(() {
      _current = i;
      _userPaused = false;
    });
    _prepare(reels, hasMore: hasMore);
    _sync();
  }

  void _togglePause() {
    setState(() => _userPaused = !_userPaused);
    _sync();
  }

  Future<void> _share(Reel reel) async {
    final link = reel.playbackUrl ?? '';
    final result = await SharePlus.instance.share(ShareParams(
      subject: reel.title,
      text: '${reel.title}\n${context.tr('reels_share_suffix')}${link.isEmpty ? '' : '\n$link'}',
    ));
    if (result.status != ShareResultStatus.dismissed) unawaited(_feed.shared(reel));
  }

  void _report2(Object? error) {
    if (error != null && mounted) showZSnack(context, errorMessage(error), tone: ZTone.bad);
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(reelFeedProvider(widget.feed));
    return ColoredBox(
      color: Colors.black,
      child: async.when(
        // Keep the reels on screen during pull-to-refresh, but show the
        // spinner when retrying after an error so Retry visibly does something.
        skipLoadingOnRefresh: !async.hasError,
        loading: () => const Center(child: ZDots(color: Colors.white, size: 9)),
        error: (e, _) => Center(
          child: _Message(
            icon: ZIcons.offline,
            text: context.tr('load_failed'),
            action: context.tr('retry'),
            onAction: () => ref.invalidate(reelFeedProvider(widget.feed)),
          ),
        ),
        data: (s) {
          if (s.items.isEmpty) {
            return RefreshIndicator(
              onRefresh: () => ref.refresh(reelFeedProvider(widget.feed).future),
              child: ListView(
                children: [
                  SizedBox(height: MediaQuery.sizeOf(context).height * 0.25),
                  widget.empty ?? _Message(icon: ZIcons.reels, text: context.tr('reels_empty')),
                ],
              ),
            );
          }
          if (_current >= s.items.length) _current = s.items.length - 1;
          // Build controllers after this frame, once we know the list.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _prepare(s.items, hasMore: s.hasMore);
            _sync();
          });
          return RefreshIndicator(
            onRefresh: () async {
              _current = 0;
              if (_pages.hasClients) _pages.jumpToPage(0);
              ref.invalidate(reelFeedProvider(widget.feed));
              await ref.read(reelFeedProvider(widget.feed).future);
            },
            child: PageView.builder(
              controller: _pages,
              scrollDirection: Axis.vertical,
              itemCount: s.items.length + (s.hasMore ? 1 : 0),
              onPageChanged: (i) {
                if (i < s.items.length) _onPage(i, s.items, s.hasMore);
              },
              itemBuilder: (context, i) {
                if (i >= s.items.length) {
                  return const Center(child: ZDots(color: Colors.white, size: 9));
                }
                final reel = s.items[i];
                return _ReelPage(
                  key: ValueKey(reel.id),
                  reel: reel,
                  video: _videos[i],
                  paused: _userPaused && i == _current,
                  onTap: _togglePause,
                  onLike: () async => _report2(await _feed.toggleLike(reel)),
                  onDoubleTapLike: () async {
                    if (!reel.likedByMe) _report2(await _feed.toggleLike(reel));
                  },
                  onSave: () async => _report2(await _feed.toggleSave(reel)),
                  onShare: () => _share(reel),
                  onComments: () => showReelComments(
                    context,
                    reel: reel,
                    onAdded: () => _feed.patch(reel.id, (r) => r.copyWith(commentCount: r.commentCount + 1)),
                    onRemoved: () => _feed.patch(reel.id, (r) => r.copyWith(commentCount: (r.commentCount - 1).clamp(0, 1 << 31))),
                  ),
                  onAuthor: reel.contributor.id.isEmpty
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ContributorScreen(contributorId: reel.contributor.id)),
                          ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _ReelPage extends StatefulWidget {
  final Reel reel;
  final _ReelVideo? video;
  final bool paused;
  final VoidCallback onTap, onLike, onDoubleTapLike, onSave, onShare, onComments;
  final VoidCallback? onAuthor;

  const _ReelPage({
    super.key,
    required this.reel,
    required this.video,
    required this.paused,
    required this.onTap,
    required this.onLike,
    required this.onDoubleTapLike,
    required this.onSave,
    required this.onShare,
    required this.onComments,
    required this.onAuthor,
  });

  @override
  State<_ReelPage> createState() => _ReelPageState();
}

class _ReelPageState extends State<_ReelPage> {
  bool _heart = false;
  bool _expanded = false;

  void _doubleTap() {
    widget.onDoubleTapLike();
    setState(() => _heart = true);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _heart = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final reel = widget.reel;
    final c = widget.video?.controller;
    final failed = widget.video?.failed ?? false;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Poster until the video is ready
        if (reel.thumbnailUrl != null)
          CachedNetworkImage(imageUrl: reel.thumbnailUrl!, fit: BoxFit.cover, errorWidget: (_, _, _) => const SizedBox()),
        if (c != null && c.value.isInitialized) _Video(controller: c),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onDoubleTap: _doubleTap,
          child: const SizedBox.expand(),
        ),
        if (c == null && !failed)
          const Center(child: ZDots(color: Colors.white70, size: 9)),
        if (failed)
          Center(child: _Message(icon: ZIcons.offline, text: context.tr('reel_cant_play'))),
        if (widget.paused)
          IgnorePointer(
            child: Center(
              child: Container(
                padding: EdgeInsets.all(18.w),
                decoration: const BoxDecoration(color: Color(0x66000000), shape: BoxShape.circle),
                child: Icon(ZIcons.play, size: 40.sp, color: Colors.white),
              ),
            ),
          ),
        IgnorePointer(
          child: Center(
            child: AnimatedScale(
              scale: _heart ? 1 : 0.4,
              duration: const Duration(milliseconds: 220),
              child: AnimatedOpacity(
                opacity: _heart ? 1 : 0,
                duration: const Duration(milliseconds: 220),
                child: Icon(ZIcons.like, size: 96.sp, color: ZaraiColors.blight),
              ),
            ),
          ),
        ),
        // Shade under the text so it reads on bright fields
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x55000000), Colors.transparent, Colors.transparent, Color(0xB3000000)],
                stops: [0, 0.18, 0.55, 1],
              ),
            ),
          ),
        ),
        // Actions down the side
        PositionedDirectional(
          end: 8.w,
          bottom: 28.h,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _Action(
                icon: ZIcons.like,
                active: reel.likedByMe,
                activeColor: ZaraiColors.blight,
                label: compactCount(reel.likeCount),
                tooltip: context.tr('reel_like'),
                onTap: widget.onLike,
              ),
              _Action(icon: ZIcons.comment, label: compactCount(reel.commentCount), tooltip: context.tr('reel_comments'), onTap: widget.onComments),
              _Action(
                icon: reel.savedByMe ? ZIcons.saved : ZIcons.save,
                active: reel.savedByMe,
                activeColor: ZaraiColors.sarson,
                label: compactCount(reel.saveCount),
                tooltip: context.tr(reel.savedByMe ? 'reel_unsave' : 'reel_save'),
                onTap: widget.onSave,
              ),
              _Action(icon: ZIcons.share, label: compactCount(reel.shareCount), tooltip: context.tr('reel_share'), onTap: widget.onShare),
            ],
          ),
        ),
        // Who, what, tags
        PositionedDirectional(
          start: 14.w,
          end: 76.w,
          bottom: 22.h,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: widget.onAuthor,
                borderRadius: BorderRadius.circular(20),
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 4.h),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ReelAvatar(author: reel.contributor, size: 34),
                      Gap(8.w),
                      Flexible(
                        child: AuthorName(
                          author: reel.contributor,
                          style: ZType.label.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Gap(4.h),
              Text(
                reel.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textDirection: textDirOf(reel.title),
                style: ZType.h3.copyWith(color: Colors.white),
              ),
              if (reel.description?.trim().isNotEmpty ?? false)
                GestureDetector(
                  onTap: () => setState(() => _expanded = !_expanded),
                  child: Text(
                    reel.description!,
                    maxLines: _expanded ? 8 : 2,
                    overflow: TextOverflow.ellipsis,
                    textDirection: textDirOf(reel.description),
                    style: ZType.bodySm.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                ),
              if (reel.allTags.isNotEmpty) ...[
                Gap(6.h),
                Wrap(
                  spacing: 6.w,
                  runSpacing: 4.h,
                  children: [
                    for (final t in reel.allTags.take(4))
                      Container(
                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(ZaraiRadius.chip),
                        ),
                        child: Text('#${tagLabel(context, t)}', style: ZType.caption.copyWith(color: Colors.white, height: 1.5)),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (c != null && c.value.isInitialized)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: VideoProgressIndicator(
              c,
              allowScrubbing: true,
              padding: EdgeInsets.only(top: 8.h),
              colors: VideoProgressColors(
                playedColor: ZaraiColors.sarson,
                bufferedColor: Colors.white.withValues(alpha: 0.3),
                backgroundColor: Colors.white.withValues(alpha: 0.12),
              ),
            ),
          ),
      ],
    );
  }
}

/// The video, filling the screen when it is upright, letterboxed when wide.
class _Video extends StatelessWidget {
  final VideoPlayerController controller;
  const _Video({required this.controller});

  @override
  Widget build(BuildContext context) {
    final size = controller.value.size;
    final upright = size.height >= size.width;
    return FittedBox(
      fit: upright ? BoxFit.cover : BoxFit.contain,
      clipBehavior: Clip.hardEdge,
      child: SizedBox(width: size.width, height: size.height, child: VideoPlayer(controller)),
    );
  }
}

class _Action extends StatelessWidget {
  final IconData icon;
  final String label;
  final String tooltip;
  final VoidCallback onTap;
  final bool active;
  final Color activeColor;
  const _Action({
    required this.icon,
    required this.label,
    required this.tooltip,
    required this.onTap,
    this.active = false,
    this.activeColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10.h),
      child: Column(
        children: [
          IconButton(
            tooltip: tooltip,
            onPressed: onTap,
            style: IconButton.styleFrom(backgroundColor: const Color(0x33000000), fixedSize: Size.square(48.w)),
            icon: Icon(icon, size: 26.sp, color: active ? activeColor : Colors.white),
          ),
          Text(
            label,
            textDirection: TextDirection.ltr,
            style: ZType.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600, height: 1.4),
          ),
        ],
      ),
    );
  }
}

/// White-on-black notice for the reels surface.
class _Message extends StatelessWidget {
  final IconData icon;
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const _Message({required this.icon, required this.text, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 32.w),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 40.sp, color: Colors.white70),
          Gap(12.h),
          Text(text, textAlign: TextAlign.center, style: ZType.body.copyWith(color: Colors.white)),
          if (action != null) ...[
            Gap(12.h),
            OutlinedButton(
              onPressed: onAction,
              style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
              child: Text(action!),
            ),
          ],
        ],
      ),
    );
  }
}

/// White-on-black empty message, for feeds that want their own wording.
class ReelsEmptyMessage extends StatelessWidget {
  final String text;
  final String? action;
  final VoidCallback? onAction;
  const ReelsEmptyMessage({super.key, required this.text, this.action, this.onAction});

  @override
  Widget build(BuildContext context) =>
      _Message(icon: ZIcons.reels, text: text, action: action, onAction: onAction);
}
