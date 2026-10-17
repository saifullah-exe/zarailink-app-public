import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/storage_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/reel_models.dart';
import '../providers/reels_providers.dart';
import 'reel_common.dart';

final _myIdProvider = FutureProvider<String?>((ref) => StorageService.instance.getUserId());

/// Comments on a reel in a bottom sheet. [onAdded] / [onRemoved] keep the
/// reel's comment count in step.
Future<void> showReelComments(
  BuildContext context, {
  required Reel reel,
  VoidCallback? onAdded,
  VoidCallback? onRemoved,
}) {
  return showZSheet<void>(
    context,
    builder: (ctx) {
      // Shrinks when the keyboard opens so the input stays on screen.
      final mq = MediaQuery.of(ctx);
      final room = mq.size.height - mq.viewInsets.bottom - mq.padding.top - 48;
      return SizedBox(
        height: room.clamp(220.0, mq.size.height * 0.72),
        child: _CommentsSheet(reel: reel, onAdded: onAdded, onRemoved: onRemoved),
      );
    },
  );
}

class _CommentsSheet extends ConsumerStatefulWidget {
  final Reel reel;
  final VoidCallback? onAdded, onRemoved;
  const _CommentsSheet({required this.reel, this.onAdded, this.onRemoved});

  @override
  ConsumerState<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends ConsumerState<_CommentsSheet> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  ReelComment? _replyTo;
  bool _sending = false;
  final _openReplies = <String>{};

  (String, String?) get _top => (widget.reel.id, null);

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    final parent = _replyTo;
    final err = parent == null
        ? await ref.read(reelCommentsProvider(_top).notifier).post(text)
        : await ref.read(reelCommentsProvider((widget.reel.id, parent.id)).notifier).post(text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (err != null) {
      showZSnack(context, err, tone: ZTone.bad);
      return;
    }
    if (parent != null) {
      ref.read(reelCommentsProvider(_top).notifier).bumpReplies(parent.id);
      _openReplies.add(parent.id);
    }
    widget.onAdded?.call();
    _input.clear();
    setState(() => _replyTo = null);
  }

  void _reply(ReelComment c) {
    setState(() => _replyTo = c);
    _focus.requestFocus();
  }

  Future<void> _delete(ReelComment c, (String, String?) list) async {
    final ok = await showZConfirm(
      context,
      title: context.tr('delete_comment_q'),
      confirmLabel: context.tr('delete'),
      destructive: true,
    );
    if (!ok) return;
    final err = await ref.read(reelCommentsProvider(list).notifier).delete(c);
    if (!mounted) return;
    if (err != null) {
      showZSnack(context, err, tone: ZTone.bad);
    } else {
      widget.onRemoved?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final comments = ref.watch(reelCommentsProvider(_top));
    final myId = ref.watch(_myIdProvider).valueOrNull;
    final ownReel = myId != null && myId == widget.reel.contributor.id;
    bool canDelete(ReelComment c) => myId != null && (c.author.id == myId || ownReel);

    return Column(
      children: [
        ZPage(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              '${context.tr('reel_comments')} · ${compactCount(widget.reel.commentCount)}',
              style: ZType.h3,
            ),
          ),
        ),
        Gap(6.h),
        const Divider(height: 1),
        Expanded(
          child: ZAsyncView<CommentsState>(
            value: comments,
            loading: const Center(child: CircularProgressIndicator()),
            onRetry: () => ref.invalidate(reelCommentsProvider(_top)),
            data: (s) {
              if (s.items.isEmpty) {
                return Center(child: ZEmptyState(icon: ZIcons.comment, title: context.tr('no_comments')));
              }
              return NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.pixels > n.metrics.maxScrollExtent - 200) {
                    ref.read(reelCommentsProvider(_top).notifier).loadMore();
                  }
                  return false;
                },
                child: ListView.builder(
                  padding: EdgeInsets.symmetric(vertical: 8.h),
                  itemCount: s.items.length + (s.hasMore ? 1 : 0),
                  itemBuilder: (context, i) {
                    if (i >= s.items.length) {
                      return Padding(
                        padding: EdgeInsets.all(12.w),
                        child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                      );
                    }
                    final c = s.items[i];
                    final key = (widget.reel.id, c.id);
                    final open = _openReplies.contains(c.id);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _CommentRow(
                          comment: c,
                          onLike: () => ref.read(reelCommentsProvider(_top).notifier).toggleLike(c),
                          onReply: () => _reply(c),
                          onDelete: canDelete(c) ? () => _delete(c, _top) : null,
                        ),
                        if (c.replyCount > 0)
                          Padding(
                            padding: EdgeInsetsDirectional.only(start: 58.w),
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                onPressed: () => setState(() => open ? _openReplies.remove(c.id) : _openReplies.add(c.id)),
                                child: Text(context.tr(open ? 'hide_replies' : 'view_replies', {'n': '${c.replyCount}'})),
                              ),
                            ),
                          ),
                        if (open)
                          Padding(
                            padding: EdgeInsetsDirectional.only(start: 40.w),
                            child: _Replies(
                              listKey: key,
                              onReply: () => _reply(c),
                              canDelete: canDelete,
                              onDelete: (r) => _delete(r, key),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
        const Divider(height: 1),
        SafeArea(
          top: false,
          child: ZPage(
            padding: EdgeInsets.symmetric(vertical: 8.h),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_replyTo != null)
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.tr('replying_to', {'name': _replyTo!.author.fullName}),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ZType.caption,
                        ),
                      ),
                      IconButton(
                        tooltip: context.tr('cancel'),
                        onPressed: () => setState(() => _replyTo = null),
                        icon: Icon(ZIcons.close, size: 16.sp),
                      ),
                    ],
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _input,
                        focusNode: _focus,
                        minLines: 1,
                        maxLines: 4,
                        maxLength: 500,
                        textInputAction: TextInputAction.send,
                        onSubmitted: (_) => _send(),
                        style: ZType.bodySm,
                        decoration: InputDecoration(
                          counterText: '',
                          hintText: context.tr('add_comment'),
                          hintStyle: ZType.bodySm.copyWith(color: AppColors.textHint),
                          isDense: true,
                          contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(22),
                            borderSide: const BorderSide(color: ZaraiColors.rule),
                          ),
                        ),
                      ),
                    ),
                    Gap(6.w),
                    IconButton.filled(
                      tooltip: context.tr('send'),
                      onPressed: _sending ? null : _send,
                      style: IconButton.styleFrom(backgroundColor: ZaraiColors.nehar),
                      icon: _sending
                          ? SizedBox.square(dimension: 18.w, child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Icon(ZIcons.send, size: 20.sp, color: Colors.white),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Replies extends ConsumerWidget {
  final (String, String?) listKey;
  final VoidCallback onReply;
  final bool Function(ReelComment) canDelete;
  final void Function(ReelComment) onDelete;
  const _Replies({required this.listKey, required this.onReply, required this.canDelete, required this.onDelete});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final replies = ref.watch(reelCommentsProvider(listKey));
    return replies.when(
      skipLoadingOnRefresh: true,
      loading: () => Padding(
        padding: EdgeInsets.all(8.w),
        child: const Center(child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))),
      ),
      error: (_, _) => TextButton(
        onPressed: () => ref.invalidate(reelCommentsProvider(listKey)),
        child: Text(context.tr('retry')),
      ),
      data: (s) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final r in s.items)
            _CommentRow(
              comment: r,
              small: true,
              onLike: () => ref.read(reelCommentsProvider(listKey).notifier).toggleLike(r),
              // A reply to a reply attaches to the top-level comment.
              onReply: onReply,
              onDelete: canDelete(r) ? () => onDelete(r) : null,
            ),
          if (s.hasMore)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: () => ref.read(reelCommentsProvider(listKey).notifier).loadMore(),
                child: Text(context.tr('more_replies')),
              ),
            ),
        ],
      ),
    );
  }
}

class _CommentRow extends StatelessWidget {
  final ReelComment comment;
  final bool small;
  final VoidCallback onLike, onReply;
  final VoidCallback? onDelete;
  const _CommentRow({
    required this.comment,
    required this.onLike,
    required this.onReply,
    this.onDelete,
    this.small = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = comment;
    return ZPage(
      padding: EdgeInsets.symmetric(vertical: 6.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ReelAvatar(author: c.author, size: small ? 28 : 34),
          Gap(10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(child: AuthorName(author: c.author, style: ZType.label.copyWith(fontSize: 13.sp))),
                    Gap(6.w),
                    Text(timeAgo(context, c.createdAt), style: ZType.caption.copyWith(fontSize: 11.sp)),
                  ],
                ),
                // Plain text: the API does not sanitise HTML.
                Text(c.text, textDirection: textDirOf(c.text), style: ZType.bodySm),
                Row(
                  children: [
                    TextButton(
                      onPressed: onReply,
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 32),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(context.tr('reply'), style: ZType.caption.copyWith(fontWeight: FontWeight.w600)),
                    ),
                    if (onDelete != null) ...[
                      Gap(12.w),
                      TextButton(
                        onPressed: onDelete,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(context.tr('delete'), style: ZType.caption.copyWith(color: ZaraiColors.blight)),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Column(
            children: [
              IconButton(
                tooltip: context.tr('reel_like'),
                visualDensity: VisualDensity.compact,
                onPressed: onLike,
                icon: Icon(ZIcons.like, size: 18.sp, color: c.likedByMe ? ZaraiColors.blight : ZaraiColors.matti),
              ),
              if (c.likeCount > 0)
                Text(compactCount(c.likeCount), textDirection: TextDirection.ltr, style: ZType.caption.copyWith(fontSize: 11.sp)),
            ],
          ),
        ],
      ),
    );
  }
}
