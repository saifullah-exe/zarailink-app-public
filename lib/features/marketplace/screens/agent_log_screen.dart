import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

import '../models/agent_log.dart';
import '../services/listing_services.dart';
import '../widgets/negotiation_card.dart' show openNegotiationChat;

/// ZaraiAgent's log for one listing, in the farmer's language (FR12.9).
final agentLogProvider = FutureProvider.autoDispose.family<List<AgentLogEntry>, String>((ref, listingId) {
  ref.watch(localeProvider); // texts follow the chosen language
  return ListingService.getAgentLog(listingId, lang: apiLang());
});

/// What ZaraiAgent did on a listing: offers it answered, counters,
/// accepts and deals, each as one plain sentence, oldest first.
class AgentLogScreen extends ConsumerWidget {
  final String listingId;
  final String crop;
  const AgentLogScreen({super.key, required this.listingId, required this.crop});

  static IconData _icon(String actor) => switch (actor) {
        'agent' => ZIcons.bot,
        'buyer' => ZIcons.cart,
        _ => ZIcons.tractor,
      };

  static Color _colour(String actor) => switch (actor) {
        'agent' => ZaraiColors.nehar,
        'buyer' => ZaraiColors.harvest,
        _ => ZaraiColors.leaf,
      };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(agentLogProvider(listingId));
    return ZScaffold(
      title: context.tr('agent_log_title'),
      body: ZAsyncView<List<AgentLogEntry>>(
        value: log,
        onRetry: () => ref.invalidate(agentLogProvider(listingId)),
        isEmpty: (l) => l.isEmpty,
        empty: ZEmptyState(icon: ZIcons.bot, title: context.tr('agent_log_empty'), message: context.tr('agent_log_empty_sub')),
        data: (items) => ZScrollBody(
          onRefresh: () => ref.refresh(agentLogProvider(listingId).future),
          children: [
            for (final e in items) ...[
              ZPanel(
                onTap: e.threadId == null
                    ? null
                    : () => openNegotiationChat(
                          context,
                          threadId: e.threadId!,
                          myRole: 'farmer',
                          otherName: e.buyerName ?? '',
                          crop: crop,
                        ),
                padding: EdgeInsets.all(12.w),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ZIconDisc(icon: _icon(e.actor), color: _colour(e.actor), size: 36),
                    Gap(10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.summary, textDirection: textDirOfLog(e.summary), style: ZType.bodySm),
                          Gap(2.h),
                          Text(
                            [
                              if (e.buyerName != null) e.buyerName!,
                              _time(context, e.at),
                            ].join(' · '),
                            style: ZType.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Gap(8.h),
            ],
          ],
        ),
      ),
    );
  }

  static String _time(BuildContext context, String iso) {
    final t = DateTime.tryParse(iso.endsWith('Z') ? iso : '${iso}Z')?.toLocal();
    if (t == null) return iso;
    final l = MaterialLocalizations.of(context);
    return '${l.formatShortDate(t)} ${l.formatTimeOfDay(TimeOfDay.fromDateTime(t))}';
  }
}

/// Urdu/Punjabi/Saraiki lines read right to left, English left to right.
TextDirection textDirOfLog(String s) =>
    RegExp(r'[؀-ۿ]').hasMatch(s) ? TextDirection.rtl : TextDirection.ltr;
