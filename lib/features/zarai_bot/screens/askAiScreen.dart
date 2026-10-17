import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../../../core/voice/voice_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../faq.dart';
import '../providers/zarai_help_provider.dart';

export '../providers/zarai_help_provider.dart' show pendingQuestionProvider;

/// Zarai Madad as its own page (opened from Home, the profile or the mic).
/// [question] is answered straight away, e.g. one spoken on the home mic.
class ZaraiHelpScreen extends StatelessWidget {
  final String? question;
  const ZaraiHelpScreen({super.key, this.question});

  @override
  Widget build(BuildContext context) => ZScaffold(
        title: context.tr('nav_ai_assistant'),
        body: Askaiscreen(initialQuestion: question),
      );
}

/// Zarai Madad: farming / app-help answers by voice or text (SDS Module 13
/// FE-2 FAQ, offline). Questions can also arrive from the global mic.
class Askaiscreen extends ConsumerStatefulWidget {
  final String? initialQuestion;
  const Askaiscreen({super.key, this.initialQuestion});

  @override
  ConsumerState<Askaiscreen> createState() => AIState();
}

class AIState extends ConsumerState<Askaiscreen> {
  final _input = TextEditingController();

  bool get _urdu => Localizations.localeOf(context).languageCode == 'ur';
  String _q(FaqEntry e) => _urdu ? e.questionUr : e.questionEn;
  String _a(FaqEntry e) => _urdu ? e.answerUr : e.answerEn;

  @override
  void initState() {
    super.initState();
    final q = widget.initialQuestion;
    if (q != null && q.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _input.text = q;
        _ask(q);
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _speak(String text) => unawaited(speakAloud(ref.read(voiceServiceProvider), text));

  void _ask(String question) {
    final x = ref.read(zaraiHelpProvider.notifier).ask(question);
    if (x == null) return;
    FocusScope.of(context).unfocus();
    _speak(x.answer == null ? context.tr('faq_no_match') : _a(x.answer!));
  }

  @override
  Widget build(BuildContext context) {
    // A question spoken on another screen (MainPage mic).
    ref.listen<String?>(pendingQuestionProvider, (_, q) {
      if (q == null) return;
      ref.read(pendingQuestionProvider.notifier).state = null;
      _input.text = q;
      _ask(q);
    });
    final exchange = ref.watch(zaraiHelpProvider);

    return Material(
      color: ZaraiColors.chuna,
      child: ZScrollBody(
        padding: EdgeInsets.only(top: 4.h, bottom: 96.h),
        children: [
          Text(context.tr('zarai_madad_sub'), style: ZType.body.copyWith(color: ZaraiColors.matti)),
          Gap(14.h),
          ZPanel(
            padding: EdgeInsets.all(14.w),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ZField(
                  label: context.tr('ask_hint').replaceAll('...', ''),
                  controller: _input,
                  hint: context.tr('ask_hint'),
                  maxLines: 3,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _ask,
                  suffix: IconButton(
                    tooltip: context.tr('ask_send'),
                    onPressed: () => _ask(_input.text),
                    icon: Icon(ZIcons.send, color: ZaraiColors.nehar, size: 22.sp),
                  ),
                ),
                Gap(12.h),
                VoiceMicButton(
                  onTranscript: (t) async {
                    _input.text = t;
                    _ask(t);
                  },
                  builder: (context, recording, busy, onTap) => ZButton(
                    kind: recording ? ZButtonKind.danger : ZButtonKind.tonal,
                    label: context.tr(recording ? 'tap_to_stop' : 'ask_by_voice'),
                    icon: recording ? ZIcons.stop : ZIcons.mic,
                    loading: busy,
                    onPressed: onTap,
                  ),
                ),
              ],
            ),
          ),
          if (exchange != null) ...[
            Gap(16.h),
            _AnswerPanel(
              asked: exchange.question,
              title: exchange.answer == null ? null : _q(exchange.answer!),
              answer: exchange.answer == null ? context.tr('faq_no_match') : _a(exchange.answer!),
              onListen: () =>
                  _speak(exchange.answer == null ? context.tr('faq_no_match') : _a(exchange.answer!)),
            ),
          ],
          Gap(24.h),
          ZSectionHeader(title: context.tr('common_questions')),
          ZPanel(
            child: Column(
              children: [
                for (var i = 0; i < faqEntries.length; i++) ...[
                  if (i > 0) const Divider(height: 1),
                  Theme(
                    // No extra lines from ExpansionTile; the panel draws them.
                    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                    child: ExpansionTile(
                      tilePadding: EdgeInsets.symmetric(horizontal: 14.w),
                      childrenPadding: EdgeInsets.fromLTRB(14.w, 0, 14.w, 10.h),
                      iconColor: ZaraiColors.nehar,
                      collapsedIconColor: ZaraiColors.matti,
                      title: Text(_q(faqEntries[i]), style: ZType.label),
                      expandedCrossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_a(faqEntries[i]), style: ZType.bodySm),
                        _ListenButton(onPressed: () => _speak(_a(faqEntries[i]))),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          Gap(12.h),
          Text(context.tr('faq_disclaimer'), style: ZType.caption),
        ],
      ),
    );
  }
}

class _AnswerPanel extends StatelessWidget {
  final String asked;
  final String? title;
  final String answer;
  final VoidCallback onListen;
  const _AnswerPanel({required this.asked, required this.title, required this.answer, required this.onListen});

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      color: ZaraiColors.selectedTint,
      borderColor: ZaraiColors.neharSoft,
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('you_asked', {'q': asked}), style: ZType.caption),
          if (title != null) ...[
            Gap(6.h),
            Text(title!, style: ZType.h3.copyWith(color: ZaraiColors.nehar)),
          ],
          Gap(6.h),
          Text(answer, style: ZType.body),
          _ListenButton(onPressed: onListen),
        ],
      ),
    );
  }
}

class _ListenButton extends StatelessWidget {
  final VoidCallback onPressed;
  const _ListenButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: TextButton.icon(
        onPressed: onPressed,
        icon: Icon(ZIcons.speaker, size: 18.sp),
        label: Text(context.tr('listen')),
      ),
    );
  }
}
