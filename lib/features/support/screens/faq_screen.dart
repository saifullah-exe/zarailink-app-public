import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/voice/voice_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../../zarai_bot/faq.dart';
import '../../zarai_bot/screens/askAiScreen.dart' show ZaraiHelpScreen;
import 'feedback_form_screen.dart';

/// FAQ and help articles (SDS Module 13 FR13.2): searchable, by topic, and
/// bundled with the app so it works without internet.
class HelpCenterScreen extends ConsumerStatefulWidget {
  final FaqTopic? initialTopic;
  const HelpCenterScreen({super.key, this.initialTopic});

  @override
  ConsumerState<HelpCenterScreen> createState() => _HelpCenterScreenState();
}

class _HelpCenterScreenState extends ConsumerState<HelpCenterScreen> {
  final _search = TextEditingController();
  late FaqTopic? _topic = widget.initialTopic;
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final urdu = Localizations.localeOf(context).languageCode == 'ur';
    final results = searchFaq(_query, topic: _topic);
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));

    return ZScaffold(
      title: context.tr('sup_faq'),
      body: ZScrollBody(
        children: [
          TextField(
            controller: _search,
            onChanged: (v) => setState(() => _query = v),
            textInputAction: TextInputAction.search,
            style: ZType.body,
            decoration: InputDecoration(
              hintText: context.tr('sup_faq_search'),
              prefixIcon: Icon(ZIcons.search, size: 20.sp),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.tr('cancel'),
                      icon: Icon(ZIcons.close, size: 18.sp),
                      onPressed: () => setState(() {
                        _search.clear();
                        _query = '';
                      }),
                    ),
              filled: true,
              fillColor: ZaraiColors.surface,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
            ),
          ),
          Gap(12.h),
          ZChoiceChips<FaqTopic?>(
            options: const [null, ...FaqTopic.values],
            selected: _topic,
            labelOf: (t) => context.tr(t == null ? 'sup_topic_all' : 'sup_topic_${t.name}'),
            onSelected: (t) => setState(() => _topic = t),
          ),
          Gap(8.h),
          Row(
            children: [
              Icon(ZIcons.offline, size: 14.sp, color: ZaraiColors.matti),
              Gap(6.w),
              Expanded(child: Text(context.tr('sup_faq_offline'), style: ZType.caption)),
            ],
          ),
          Gap(12.h),
          if (results.isEmpty)
            ZEmptyState(
              icon: ZIcons.search,
              title: context.tr('sup_faq_none'),
              message: context.tr('sup_faq_none_sub'),
              actionLabel: context.tr('sup_ask_dost'),
              onAction: () => push(ZaraiHelpScreen(question: _query.trim().isEmpty ? null : _query.trim())),
            )
          else
            ZPanel(
              padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
              child: Column(
                children: [
                  for (final (i, e) in results.indexed) ...[
                    if (i > 0) const Divider(height: 1),
                    _FaqTile(entry: e, urdu: urdu, startOpen: results.length == 1),
                  ],
                ],
              ),
            ),
          Gap(16.h),
          Text(context.tr('faq_disclaimer'), style: ZType.caption),
          Gap(16.h),
          // Not answered here: the AI assistant, then the team.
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
                  icon: ZIcons.notes,
                  iconColor: ZaraiColors.harvest,
                  title: context.tr('sup_feedback'),
                  subtitle: context.tr('sup_feedback_sub'),
                  onTap: () => push(const FeedbackFormScreen()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FaqTile extends ConsumerWidget {
  final FaqEntry entry;
  final bool urdu, startOpen;
  const _FaqTile({required this.entry, required this.urdu, required this.startOpen});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final answer = urdu ? entry.answerUr : entry.answerEn;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        key: PageStorageKey('faq_${entry.id}_$startOpen'),
        initiallyExpanded: startOpen,
        tilePadding: EdgeInsets.symmetric(horizontal: 6.w),
        childrenPadding: EdgeInsets.fromLTRB(6.w, 0, 6.w, 10.h),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        title: Text(urdu ? entry.questionUr : entry.questionEn, style: ZType.label),
        children: [
          Text(answer, style: ZType.bodySm),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton.icon(
              onPressed: () => unawaited(speakAloud(ref.read(voiceServiceProvider), answer)),
              icon: Icon(ZIcons.speaker, size: 18.sp),
              label: Text(context.tr('listen')),
            ),
          ),
        ],
      ),
    );
  }
}
