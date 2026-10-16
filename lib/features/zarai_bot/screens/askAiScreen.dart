import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../../../core/voice/voice_service.dart';
import '../faq.dart';

/// A question handed over from the global mic (MainPage) to the assistant tab.
final pendingQuestionProvider = StateProvider<String?>((_) => null);

/// Zarai Madad: farming / app-help answers by voice or text (SDS Module 13
/// FE-2 FAQ, offline). Questions can also arrive from the global mic.
class Askaiscreen extends ConsumerStatefulWidget {
  const Askaiscreen({super.key});

  @override
  ConsumerState<Askaiscreen> createState() => AIState();
}

class AIState extends ConsumerState<Askaiscreen> {
  final _input = TextEditingController();
  String? _asked;
  FaqEntry? _answer;

  bool get _urdu => Localizations.localeOf(context).languageCode == 'ur';
  String _q(FaqEntry e) => _urdu ? e.questionUr : e.questionEn;
  String _a(FaqEntry e) => _urdu ? e.answerUr : e.answerEn;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _speak(String text) => unawaited(speakAloud(ref.read(voiceServiceProvider), text));

  void _ask(String question) {
    if (question.trim().isEmpty) return;
    final e = matchFaq(question);
    setState(() {
      _asked = question.trim();
      _answer = e;
    });
    _speak(e == null ? context.tr('faq_no_match') : _a(e));
  }

  @override
  Widget build(BuildContext context) {
    // question spoken on another screen (MainPage mic)
    ref.listen<String?>(pendingQuestionProvider, (_, q) {
      if (q == null) return;
      ref.read(pendingQuestionProvider.notifier).state = null;
      _input.text = q;
      _ask(q);
    });

    return Scaffold(
      backgroundColor: AppColors.backgroundColor,
      body: ListView(
        padding: EdgeInsets.all(16.w),
        children: [
          Text(context.tr('zarai_madad'),
              style: TextStyle(fontSize: 22.sp, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
          SizedBox(height: 4.h),
          Text(context.tr('zarai_madad_sub'),
              style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary, height: 1.5)),
          SizedBox(height: 16.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _input,
                  textInputAction: TextInputAction.search,
                  onSubmitted: _ask,
                  decoration: InputDecoration(
                    hintText: context.tr('ask_hint'),
                    filled: true,
                    fillColor: AppColors.matWhite,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12.r)),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => _ask(_input.text),
                icon: const Icon(Icons.send_rounded),
                color: AppColors.forestGreen,
              ),
            ],
          ),
          SizedBox(height: 10.h),
          VoiceMicButton(
            label: context.tr('ask_by_voice'),
            onTranscript: (t) async {
              _input.text = t;
              _ask(t);
            },
          ),
          if (_asked != null) ...[
            SizedBox(height: 16.h),
            Container(
              padding: EdgeInsets.all(14.w),
              decoration: BoxDecoration(
                color: AppColors.mintCream,
                borderRadius: BorderRadius.circular(12.r),
                border: Border.all(color: AppColors.lightMint),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(context.tr('you_asked', {'q': _asked!}),
                      style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary)),
                  SizedBox(height: 8.h),
                  if (_answer != null)
                    Text(_q(_answer!),
                        style: TextStyle(fontSize: 15.sp, fontWeight: FontWeight.w700, color: AppColors.deepGreen)),
                  SizedBox(height: 6.h),
                  Text(_answer == null ? context.tr('faq_no_match') : _a(_answer!),
                      style: TextStyle(fontSize: 14.sp, height: 1.7, color: AppColors.textPrimary)),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: IconButton(
                      onPressed: () => _speak(_answer == null ? context.tr('faq_no_match') : _a(_answer!)),
                      icon: const Icon(Icons.volume_up_rounded),
                      color: AppColors.forestGreen,
                      tooltip: context.tr('listen'),
                    ),
                  ),
                ],
              ),
            ),
          ],
          SizedBox(height: 20.h),
          Text(context.tr('common_questions'),
              style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
          SizedBox(height: 6.h),
          for (final e in faqEntries)
            Card(
              margin: EdgeInsets.only(bottom: 8.h),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10.r),
                side: BorderSide(color: AppColors.lightMint),
              ),
              child: ExpansionTile(
                title: Text(_q(e), style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600)),
                childrenPadding: EdgeInsets.fromLTRB(16.w, 0, 8.w, 8.h),
                children: [
                  Text(_a(e), style: TextStyle(fontSize: 13.sp, height: 1.7)),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: IconButton(
                      onPressed: () => _speak(_a(e)),
                      icon: const Icon(Icons.volume_up_rounded),
                      color: AppColors.forestGreen,
                      tooltip: context.tr('listen'),
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(height: 8.h),
          Text(context.tr('faq_disclaimer'),
              style: TextStyle(fontSize: 11.sp, color: AppColors.textSecondary, fontStyle: FontStyle.italic)),
          SizedBox(height: 80.h), // room for the floating mic
        ],
      ),
    );
  }
}
