import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import 'negotiation_card.dart' show UnreadBadge, openDeal, openNegotiationChat, stageLabel;

/// Negotiation threads in three tabs: active, deals (an accepted offer
/// waiting for the farmer's confirmation, or a confirmed deal), closed.
/// Threads where I sell open the farmer's voice chat; threads where I buy
/// open the standard one. [farmer] is only the fallback when the API does
/// not say which side the other party is on.
class ThreadInbox extends ConsumerWidget {
  final bool farmer;
  final List<String> tabKeys;
  final List<String> emptyKeys;

  const ThreadInbox({
    super.key,
    required this.farmer,
    this.tabKeys = const ['tab_active', 'tab_deals', 'tab_closed'],
    this.emptyKeys = const ['no_active_neg', 'no_deals', 'no_closed'],
  });

  /// 0 active, 1 deals, 2 closed.
  static int _tabOf(ThreadSummary t, NegotiationView? v) {
    if (t.status == 'deal_made') return 1;
    if (!t.isActive) return 2;
    final accepted = v != null
        ? v.stage == NegotiationStage.accepted
        : t.lastMessagePreview == '[offer_accepted]'; // details not loaded yet
    return accepted ? 1 : 0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threads = ref.watch(myThreadsProvider);
    // Not awaited: the list shows at once and the labels sharpen when ready.
    final stages = ref.watch(openThreadStagesProvider).valueOrNull ?? const {};
    return DefaultTabController(
      length: 3,
      child: Material(
        color: ZaraiColors.chuna,
        child: Column(
          children: [
            ZPage(
              child: TabBar(
                isScrollable: true,
                tabAlignment: TabAlignment.start,
                labelStyle: ZType.label,
                unselectedLabelStyle: ZType.label.copyWith(fontWeight: FontWeight.w500),
                tabs: [for (final k in tabKeys) Tab(text: context.tr(k))],
              ),
            ),
            Expanded(
              child: ZAsyncView<List<ThreadSummary>>(
                value: threads,
                onRetry: () => ref.invalidate(myThreadsProvider),
                data: (all) => TabBarView(
                  children: [
                    for (var i = 0; i < 3; i++)
                      _List(
                        threads: all.where((t) => _tabOf(t, stages[t.id]) == i).toList(),
                        stages: stages,
                        empty: context.tr(emptyKeys[i]),
                        farmer: farmer,
                        onRefresh: () async {
                          refreshMarketActivity(ref.invalidate);
                          await ref.read(myThreadsProvider.future);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  final List<ThreadSummary> threads;
  final Map<String, NegotiationView> stages;
  final String empty;
  final bool farmer;
  final Future<void> Function() onRefresh;
  const _List({
    required this.threads,
    required this.stages,
    required this.empty,
    required this.farmer,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    return ZScrollBody(
      onRefresh: onRefresh,
      padding: EdgeInsets.only(top: 14.h, bottom: 32.h),
      children: threads.isEmpty
          ? [ZEmptyState(icon: ZIcons.chat, title: empty)]
          : [
              ZPanel(
                child: Column(
                  children: [
                    for (var i = 0; i < threads.length; i++) ...[
                      if (i > 0) const Divider(height: 1, indent: 12, endIndent: 12),
                      ThreadRow(thread: threads[i], farmer: farmer, view: stages[threads[i].id]),
                    ],
                  ],
                ),
              ),
            ],
    );
  }
}

/// One conversation: crop photo, crop and other party, last message, state.
class ThreadRow extends StatelessWidget {
  final ThreadSummary thread;
  final bool farmer;

  /// The thread's detail, when loaded: says whose turn it is or that the
  /// offer was accepted.
  final NegotiationView? view;
  const ThreadRow({super.key, required this.thread, required this.farmer, this.view});

  bool get _seller =>
      view != null ? view!.myRole == 'farmer' : (thread.otherPartyRole == null ? farmer : thread.iAmSeller);

  @override
  Widget build(BuildContext context) {
    final myRole = _seller ? 'farmer' : 'buyer';
    final (label, tone) = switch (thread.status) {
      'deal_made' => (context.tr('st_deal_made'), ZTone.good),
      'closed_by_buyer' => (context.tr('st_inbox_closed'), ZTone.neutral),
      'closed_by_seller' => (context.tr('st_inbox_closed_seller'), ZTone.neutral),
      _ when view != null => stageLabel(context, view!.stage, myRole),
      _ when thread.lastMessagePreview == '[offer_accepted]' => stageLabel(context, NegotiationStage.accepted, myRole),
      _ => (context.tr('st_negotiating'), ZTone.warn),
    };
    final preview = messagePreview(context, thread.lastMessagePreview);
    return InkWell(
      onTap: () => openNegotiationChat(
        context,
        threadId: thread.id,
        myRole: myRole,
        otherName: thread.otherPartyName,
        crop: thread.cropType,
      ),
      child: Padding(
        padding: EdgeInsets.all(12.w),
        child: Row(
          children: [
            ZNetImage(
              url: thread.imageUrl,
              width: 56.w,
              height: 56.w,
              placeholderIcon: cropInfo(thread.cropType).icon,
              placeholderEmoji: cropInfo(thread.cropType).emoji,
              placeholderColor: cropInfo(thread.cropType).color,
            ),
            Gap(12.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          context.trValue(thread.cropType),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ZType.h3,
                        ),
                      ),
                      Flexible(child: ZStatusPill(label: label, tone: tone)),
                      if (thread.unreadCount > 0) ...[Gap(6.w), UnreadBadge(count: thread.unreadCount)],
                    ],
                  ),
                  Text(thread.otherPartyName, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.label),
                  if (preview.isNotEmpty)
                    Text(
                      preview,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: textDirOf(preview),
                      style: ZType.caption,
                    ),
                ],
              ),
            ),
            Gap(6.w),
            if (thread.dealId != null)
              IconButton(
                tooltip: context.tr('view_deal'),
                onPressed: () => openDeal(context, thread.dealId!),
                icon: Icon(ZIcons.deal, size: 20.sp, color: ZaraiColors.nehar),
              )
            else
              Icon(ZIcons.chevronForward, size: 18.sp, color: ZaraiColors.matti),
          ],
        ),
      ),
    );
  }
}

/// The inbox preview of the last message. The API sends system messages as
/// "[offer_accepted]", "[offer]", "[voice]"...; show those as words.
String messagePreview(BuildContext context, String? raw) {
  final text = raw?.trim() ?? '';
  final m = RegExp(r'^\[([a-z_]+)\]$').firstMatch(text);
  if (m == null) return text;
  return switch (m.group(1)) {
    'offer_accepted' => context.tr('sys_offer_accepted'),
    'offer_rejected' => context.tr('sys_offer_rejected'),
    'deal_confirmed' => context.tr('sys_deal_confirmed'),
    'thread_closed' => context.tr('sys_thread_closed'),
    'offer' => context.tr('pv_offer'),
    'voice' => context.tr('pv_voice'),
    _ => text,
  };
}
