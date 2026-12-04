import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/errors/app_error.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../../zarai_bot/screens/askAiScreen.dart' show ZaraiHelpScreen;
import '../models/support_models.dart';
import '../providers/support_providers.dart';
import '../widgets/support_widgets.dart';
import 'faq_screen.dart';
import 'feedback_form_screen.dart';

/// Help & Support (SDS Module 13): the AI assistant and FAQ any time, the
/// support team (call back, feedback) with its hours, and the user's own
/// requests with their status.
class SupportScreen extends ConsumerWidget {
  const SupportScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    await ref.read(supportRepositoryProvider).flush();
    refreshSupportLists(ref.invalidate);
    await ref.read(myFeedbackProvider.future).catchError((_) => const <FeedbackItem>[]);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    final open = SupportHours.zarailink.isOpen(ref.watch(supportClockProvider)());

    return ZScaffold(
      title: context.tr('sup_title'),
      body: ZScrollBody(
        onRefresh: () => _refresh(ref),
        children: [
          const SupportHoursCard(),
          Gap(20.h),
          ZSectionHeader(title: context.tr('sup_get_help')),
          ZPanel(
            child: Column(
              children: [
                ZMenuTile(
                  icon: ZIcons.bot,
                  iconColor: ZaraiColors.sky,
                  title: context.tr('sup_ask_dost'),
                  subtitle: context.tr('sup_ask_dost_sub'),
                  onTap: () => push(const ZaraiHelpScreen()),
                ),
                const Divider(height: 1, indent: 66),
                ZMenuTile(
                  icon: ZIcons.book,
                  iconColor: ZaraiColors.nehar,
                  title: context.tr('sup_faq'),
                  subtitle: context.tr('sup_faq_sub'),
                  onTap: () => push(const HelpCenterScreen()),
                ),
              ],
            ),
          ),
          Gap(20.h),
          ZSectionHeader(title: context.tr('sup_contact_team')),
          ZPanel(
            child: Column(
              children: [
                ZMenuTile(
                  icon: ZIcons.call,
                  iconColor: ZaraiColors.leaf,
                  title: context.tr('sup_callback'),
                  subtitle: context.tr(open ? 'sup_callback_sub' : 'sup_callback_closed'),
                  onTap: () =>
                      open ? push(const FeedbackFormScreen(callback: true)) : showSupportClosedSheet(context, ref),
                ),
                const Divider(height: 1, indent: 66),
                ZMenuTile(
                  icon: ZIcons.notes,
                  iconColor: ZaraiColors.harvest,
                  title: context.tr('sup_feedback'),
                  subtitle: context.tr('sup_feedback_sub'),
                  onTap: () => push(const FeedbackFormScreen()),
                ),
              ],
            ),
          ),
          Gap(20.h),
          ZSectionHeader(title: context.tr('sup_my_requests')),
          const _MyRequests(),
        ],
      ),
    );
  }
}

class _MyRequests extends ConsumerWidget {
  const _MyRequests();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(supportOutboxProvider).valueOrNull ?? const <FeedbackDraft>[];
    final sent = ref.watch(myFeedbackProvider);
    final items = sent.valueOrNull ?? const <FeedbackItem>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final d in waiting.reversed) QueuedDraftTile(draft: d),
        if (sent.isLoading && items.isEmpty)
          Padding(
            padding: EdgeInsets.symmetric(vertical: 16.h),
            child: const Center(child: ZDots()),
          )
        else if (sent.hasError && items.isEmpty)
          ZBanner(
            tone: ZTone.warn,
            message: errorMessage(sent.error!),
            action: TextButton(onPressed: () => ref.invalidate(myFeedbackProvider), child: Text(context.tr('retry'))),
          )
        else if (items.isEmpty && waiting.isEmpty)
          ZEmptyState(
            icon: ZIcons.notes,
            title: context.tr('sup_no_requests'),
            message: context.tr('sup_no_requests_sub'),
          ),
        for (final i in items) FeedbackItemTile(item: i),
      ],
    );
  }
}
