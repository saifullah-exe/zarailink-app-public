import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/negotiation_models.dart';
import '../providers/marketplace_providers.dart';
import 'negotiation_card.dart' show UnreadBadge, openDeal, openNegotiationChat;

/// Negotiation threads in three tabs: active, deals made, closed.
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

  static const _groups = [
    {'open', 'active'},
    {'deal_made'},
    {'closed_by_buyer', 'closed_by_seller'},
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final threads = ref.watch(myThreadsProvider);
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
                        threads: all.where((t) => _groups[i].contains(t.status)).toList(),
                        empty: context.tr(emptyKeys[i]),
                        farmer: farmer,
                        onRefresh: () => ref.refresh(myThreadsProvider.future),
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
  final String empty;
  final bool farmer;
  final Future<void> Function() onRefresh;
  const _List({required this.threads, required this.empty, required this.farmer, required this.onRefresh});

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
                      ThreadRow(thread: threads[i], farmer: farmer),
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
  const ThreadRow({super.key, required this.thread, required this.farmer});

  bool get _seller => thread.otherPartyRole == null ? farmer : thread.iAmSeller;

  @override
  Widget build(BuildContext context) {
    final (label, tone) = switch (thread.status) {
      'deal_made' => ('st_deal_made', ZTone.good),
      'closed_by_buyer' => ('st_inbox_closed', ZTone.neutral),
      'closed_by_seller' => ('st_inbox_closed_seller', ZTone.neutral),
      _ => ('st_negotiating', ZTone.warn),
    };
    return InkWell(
      onTap: () => openNegotiationChat(
        context,
        threadId: thread.id,
        myRole: _seller ? 'farmer' : 'buyer',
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
                      ZStatusPill(label: context.tr(label), tone: tone),
                      if (thread.unreadCount > 0) ...[Gap(6.w), UnreadBadge(count: thread.unreadCount)],
                    ],
                  ),
                  Text(thread.otherPartyName, maxLines: 1, overflow: TextOverflow.ellipsis, style: ZType.label),
                  if (thread.lastMessagePreview?.isNotEmpty == true)
                    Text(
                      thread.lastMessagePreview!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textDirection: textDirOf(thread.lastMessagePreview),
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
