import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../crop/widgets/crop_widgets.dart' show fmtDate;
import '../../zarai_bot/screens/askAiScreen.dart' show ZaraiHelpScreen;
import '../models/support_models.dart';
import '../providers/support_providers.dart';
import '../screens/faq_screen.dart';

/// "Opens Monday, 9:00" for the next opening after [now].
String opensText(BuildContext context, SupportHours hours, DateTime now) {
  final next = hours.nextOpening(now);
  if (next == null) return context.tr('sup_open_now');
  final today = SupportHours.pakistanTime(now);
  final days = DateTime.utc(
    next.year,
    next.month,
    next.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  final day = switch (days) {
    0 => context.tr('sup_today'),
    1 => context.tr('sup_tomorrow'),
    _ => context.tr('sup_wd_${next.weekday}'),
  };
  return context.tr('sup_opens', {'day': day, 'h': '${hours.openHour}'});
}

/// Support team hours, shown before any request (FR13.3), with whether the
/// team is in right now.
class SupportHoursCard extends ConsumerWidget {
  const SupportHoursCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const hours = SupportHours.zarailink;
    final now = ref.watch(supportClockProvider)();
    final open = hours.isOpen(now);
    return ZPanel(
      padding: EdgeInsets.all(14.w),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ZIconDisc(icon: ZIcons.clock, color: open ? ZaraiColors.leaf : ZaraiColors.harvest),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('sup_hours_title'), style: ZType.label),
                Text(context.tr('sup_hours'), style: ZType.bodySm),
                Gap(6.h),
                ZStatusPill(
                  label: open ? context.tr('sup_open_now') : opensText(context, hours, now),
                  tone: open ? ZTone.good : ZTone.warn,
                  icon: open ? ZIcons.ok : ZIcons.waiting,
                ),
                Gap(6.h),
                Text(context.tr('sup_ai_always'), style: ZType.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Outside support hours the user is sent to ZaraiDost and the FAQ instead
/// (FR13.3 business rule).
Future<void> showSupportClosedSheet(BuildContext context, WidgetRef ref) {
  final now = ref.read(supportClockProvider)();
  return showZSheet<void>(
    context,
    builder: (ctx) {
      void open(Widget w) {
        Navigator.pop(ctx);
        Navigator.push(context, MaterialPageRoute(builder: (_) => w));
      }

      return ZPage(
        padding: EdgeInsets.only(bottom: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ctx.tr('sup_closed_title'), style: ZType.h2),
            Gap(6.h),
            Text(ctx.tr('sup_closed_body', {'when': opensText(ctx, SupportHours.zarailink, now)}), style: ZType.bodySm),
            Gap(16.h),
            ZButton(label: ctx.tr('sup_ask_dost'), icon: ZIcons.bot, onPressed: () => open(const ZaraiHelpScreen())),
            Gap(10.h),
            ZButton.secondary(
              label: ctx.tr('sup_faq'),
              icon: ZIcons.book,
              onPressed: () => open(const HelpCenterScreen()),
            ),
          ],
        ),
      );
    },
  );
}

IconData categoryIcon(FeedbackCategory c) => switch (c) {
  FeedbackCategory.bug => ZIcons.bug,
  FeedbackCategory.feature => ZIcons.star,
  FeedbackCategory.general => ZIcons.notes,
  FeedbackCategory.support => ZIcons.call,
};

Color categoryColor(FeedbackCategory c) => switch (c) {
  FeedbackCategory.bug => ZaraiColors.blight,
  FeedbackCategory.feature => ZaraiColors.harvest,
  FeedbackCategory.general => ZaraiColors.sky,
  FeedbackCategory.support => ZaraiColors.leaf,
};

(String, ZTone) statusLabel(BuildContext context, String status) => switch (status) {
  'resolved' => (context.tr('sup_st_resolved'), ZTone.good),
  'in_review' => (context.tr('sup_st_in_review'), ZTone.info),
  _ => (context.tr('sup_st_open'), ZTone.brand),
};

/// One sent request (from the server) in "My requests".
class FeedbackItemTile extends StatelessWidget {
  final FeedbackItem item;
  const FeedbackItemTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final (label, tone) = statusLabel(context, item.status);
    return _RequestRow(
      category: item.category,
      title: item.title,
      meta: '${fmtDate(context, item.createdAt, year: true)} · ${item.ticketNo}',
      pill: ZStatusPill(label: label, tone: tone),
      onTap: () => _showDetails(context, item),
    );
  }

  static void _showDetails(BuildContext context, FeedbackItem item) {
    final (label, tone) = statusLabel(context, item.status);
    showZSheet<void>(
      context,
      builder: (ctx) => ZPage(
        padding: EdgeInsets.only(bottom: 24.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8.w,
              runSpacing: 6.h,
              children: [
                ZStatusPill(label: ctx.tr('sup_cat_${item.category.api}'), icon: categoryIcon(item.category)),
                ZStatusPill(label: label, tone: tone),
              ],
            ),
            Gap(10.h),
            Text(item.title, style: ZType.h3),
            Gap(4.h),
            Text(
              ctx.tr('sup_ticket_line', {'ticket': item.ticketNo, 'date': fmtDate(ctx, item.createdAt, year: true)}),
              style: ZType.caption,
            ),
            if (item.description != null) ...[
              Gap(12.h),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 260.h),
                child: SingleChildScrollView(child: Text(item.description!, style: ZType.bodySm)),
              ),
            ],
            if (item.screenshotUrl != null) ...[
              Gap(12.h),
              ZNetImage(url: item.screenshotUrl, height: 180.h, width: double.infinity, fit: BoxFit.contain),
            ],
            Gap(12.h),
            Text(ctx.tr(item.status == 'resolved' ? 'sup_resolved_note' : 'sup_reply_time'), style: ZType.caption),
          ],
        ),
      ),
    );
  }
}

/// A request still waiting on the phone for a connection.
class QueuedDraftTile extends StatelessWidget {
  final FeedbackDraft draft;
  const QueuedDraftTile({super.key, required this.draft});

  @override
  Widget build(BuildContext context) => _RequestRow(
    category: draft.category,
    title: draft.title,
    meta: fmtDate(context, draft.createdAt, year: true),
    pill: ZStatusPill(label: context.tr('sup_st_waiting'), tone: ZTone.warn, icon: ZIcons.offline),
  );
}

class _RequestRow extends StatelessWidget {
  final FeedbackCategory category;
  final String title, meta;
  final Widget pill;
  final VoidCallback? onTap;
  const _RequestRow({required this.category, required this.title, required this.meta, required this.pill, this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 8.h),
    child: ZPanel(
      onTap: onTap,
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
      child: Row(
        children: [
          ZIconDisc(icon: categoryIcon(category), color: categoryColor(category), size: 38),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: ZType.label),
                Text('${context.tr('sup_cat_${category.api}')} · $meta', style: ZType.caption),
                Gap(4.h),
                pill,
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
