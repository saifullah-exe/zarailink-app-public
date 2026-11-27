import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/constants/crops.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/router/app_routes.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../../../core/voice/voice_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../../crop/models/crop_models.dart';
import '../../crop/providers/crop_providers.dart';
import '../../crop/screens/add_crop_screen.dart';
import '../../crop/screens/crop_dashboard_screen.dart';
import '../../crop/screens/crop_hub_screen.dart';
import '../../crop/screens/planting_advisor_screen.dart';
import '../../market_insights/screens/market_insights_screen.dart';
import '../../marketplace/screens/FarmerOrdersScreen.dart';
import '../../marketplace/screens/MarketPlacePage.dart';
import '../../soil_analysis/screens/soilanalysis.dart';
import '../faq.dart';
import '../models/chat_models.dart';
import '../providers/chat_provider.dart';
import '../providers/zarai_help_provider.dart';

export '../providers/zarai_help_provider.dart' show pendingQuestionProvider;

/// ZaraiDost as its own page (Home tile, crop dashboard, profile, the mic).
/// [question] is asked straight away, e.g. one spoken on the home mic;
/// [focusCropId] sets the crop the conversation is about.
class ZaraiHelpScreen extends ConsumerWidget {
  final String? question;
  final String? focusCropId;
  const ZaraiHelpScreen({super.key, this.question, this.focusCropId});

  @override
  Widget build(BuildContext context, WidgetRef ref) => ZScaffold(
    title: context.tr('dost_title'),
    actions: [
      IconButton(
        tooltip: context.tr('common_questions'),
        onPressed: () => showCommonQuestions(context, ref),
        icon: Icon(ZIcons.book, color: ZaraiColors.nehar, size: 22.sp),
      ),
      IconButton(
        tooltip: context.tr('dost_new_chat'),
        onPressed: () => ref.read(chatProvider.notifier).newChat(),
        icon: Icon(ZIcons.add, color: ZaraiColors.nehar, size: 22.sp),
      ),
    ],
    body: Askaiscreen(initialQuestion: question, focusCropId: focusCropId),
  );
}

/// ZaraiDost: the farmer's AI advisor (SDS Module 3 FR3.3, Fig 3.7). Text or
/// voice in Urdu / Punjabi / English; answers in the app language, with
/// action cards to the right screen. Knows the farmer's crops, weather,
/// scans, listings and deals; falls back to on-phone answers when offline.
class Askaiscreen extends ConsumerStatefulWidget {
  final String? initialQuestion;
  final String? focusCropId;
  const Askaiscreen({super.key, this.initialQuestion, this.focusCropId});

  @override
  ConsumerState<Askaiscreen> createState() => AIState();
}

class AIState extends ConsumerState<Askaiscreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();

  String get _lang => Localizations.localeOf(context).languageCode == 'ur' ? 'ur' : 'en';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.focusCropId != null) ref.read(chatProvider.notifier).setFocus(widget.focusCropId);
      final q = widget.initialQuestion;
      if (q != null && q.trim().isNotEmpty) _ask(q, byVoice: true);
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _toBottom() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  });

  void _speak(String text) => unawaited(speakAloud(ref.read(voiceServiceProvider), text));

  Future<void> _ask(String question, {bool byVoice = false}) async {
    final q = question.trim();
    if (q.isEmpty) return;
    _input.clear();
    FocusScope.of(context).unfocus();
    _toBottom();
    final reply = await ref.read(chatProvider.notifier).send(q, lang: _lang, byVoice: byVoice);
    if (!mounted || reply == null) return;
    _toBottom();
    // Low-literacy users who asked by voice hear the answer (SDS UI-4).
    if (byVoice) _speak(reply.spoken);
  }

  Future<void> _run(DostAction a) async {
    void push(Widget w) => Navigator.push(context, MaterialPageRoute(builder: (_) => w));
    final crops = ref.read(cropsProvider).valueOrNull ?? const <Crop>[];
    Crop? crop() =>
        crops.where((c) => c.id == a.cropId).firstOrNull ??
        crops
            .where((c) => c.isActive && a.crop != null && c.cropType.toLowerCase() == a.crop!.toLowerCase())
            .firstOrNull ??
        crops.where((c) => c.id == ref.read(chatProvider).focusCropId).firstOrNull;
    switch (a.type) {
      case DostActionType.openDiseaseScan:
        ZaraiRoutes.toDiseaseScan(context, ref);
      case DostActionType.openSoil:
        push(ZScaffold(title: context.tr('nav_soil'), body: const SoilAnalysis()));
      case DostActionType.openCropHub:
        push(const CropHubScreen());
      case DostActionType.openCropDashboard:
        final c = crop();
        push(c == null ? const CropHubScreen() : CropDashboardScreen(cropId: c.id));
      case DostActionType.openPlantingAdvisor:
        push(PlantingAdvisorScreen(initialCrop: a.crop));
      case DostActionType.addCrop:
        push(AddCropScreen(initialCrop: a.crop));
      case DostActionType.logTreatment:
        final c = crop();
        if (c == null) {
          push(const CropHubScreen());
        } else {
          await showTreatmentSheet(context, ref, c);
        }
      case DostActionType.openMandi:
        push(const Marketplacepage());
      case DostActionType.openMarketRates:
        push(const MarketInsightsScreen());
      case DostActionType.openOrders:
        push(const FarmerOrdersScreen());
      case DostActionType.openCommonQuestions:
        await showCommonQuestions(context, ref);
    }
  }

  List<String> _suggestions(ChatState chat, List<Crop> active) {
    final focus = active.where((c) => c.id == chat.focusCropId).firstOrNull;
    if (focus != null) {
      final crop = context.trValue(focus.cropType);
      return [
        context.tr('dost_sug_today'),
        context.tr('dost_sug_irrigation', {'crop': crop}),
        context.tr('dost_sug_fertiliser', {'crop': crop}),
        context.tr('dost_sug_watch', {'crop': crop}),
        context.tr('dost_sug_weather'),
      ];
    }
    return [
      if (active.isNotEmpty) context.tr('dost_sug_today'),
      context.tr('dost_sug_sow'),
      context.tr('dost_sug_rust'),
      context.tr('dost_sug_weather'),
      context.tr('dost_sug_sell'),
    ];
  }

  @override
  Widget build(BuildContext context) {
    // A question spoken on another screen (MainPage mic).
    ref.listen<String?>(pendingQuestionProvider, (_, q) {
      if (q == null) return;
      ref.read(pendingQuestionProvider.notifier).state = null;
      _ask(q, byVoice: true);
    });
    final chat = ref.watch(chatProvider);
    final active = (ref.watch(cropsProvider).valueOrNull ?? const <Crop>[]).where((c) => c.isActive).toList();
    final lastReply = chat.messages.where((m) => !m.fromUser).lastOrNull;

    return Material(
      color: ZaraiColors.chuna,
      child: Column(
        children: [
          if (active.isNotEmpty) _FocusBar(crops: active, selected: chat.focusCropId),
          Expanded(
            child: chat.messages.isEmpty
                ? _Intro(suggestions: _suggestions(chat, active), onAsk: _ask)
                : LayoutBuilder(
                    builder: (context, box) {
                      final side = ZBreakpoints.sidePadding(box.maxWidth);
                      return ListView(
                        controller: _scroll,
                        padding: EdgeInsets.fromLTRB(side, 12.h, side, 12.h),
                        children: [
                          for (final m in chat.messages)
                            m.fromUser
                                ? _UserBubble(message: m)
                                : _DostBubble(message: m, onAction: _run, onListen: () => _speak(m.spoken)),
                          if (chat.sending) const _Typing(),
                          if (!chat.sending && lastReply != null && lastReply.followUps.isNotEmpty)
                            _FollowUps(items: lastReply.followUps, onAsk: _ask),
                        ],
                      );
                    },
                  ),
          ),
          _Composer(controller: _input, sending: chat.sending, onSend: _ask),
        ],
      ),
    );
  }
}

/// Which crop the conversation is about.
class _FocusBar extends ConsumerWidget {
  final List<Crop> crops;
  final String? selected;
  const _FocusBar({required this.crops, required this.selected});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final n = ref.read(chatProvider.notifier);
    return Container(
      color: ZaraiColors.surface,
      height: 54.h,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 8.w),
            child: ChoiceChip(
              selected: selected == null,
              showCheckmark: false,
              label: Text(context.tr('dost_about_general')),
              onSelected: (_) => n.setFocus(null),
            ),
          ),
          for (final c in crops)
            Padding(
              padding: EdgeInsetsDirectional.only(end: 8.w),
              child: ChoiceChip(
                selected: selected == c.id,
                showCheckmark: false,
                avatar: cropInfo(c.cropType).glyph(18.sp),
                label: Text([context.trValue(c.cropType), if (c.plotName != null) c.plotName!].join(' · ')),
                onSelected: (_) => n.setFocus(c.id),
              ),
            ),
        ],
      ),
    );
  }
}

class _Intro extends StatelessWidget {
  final List<String> suggestions;
  final void Function(String) onAsk;
  const _Intro({required this.suggestions, required this.onAsk});

  @override
  Widget build(BuildContext context) {
    return ZScrollBody(
      padding: EdgeInsets.only(top: 16.h, bottom: 16.h),
      children: [
        Center(
          child: ZIconDisc(icon: ZIcons.bot, color: ZaraiColors.nehar, size: 64, solid: true),
        ),
        Gap(12.h),
        Text(context.tr('dost_hello'), textAlign: TextAlign.center, style: ZType.h2),
        Gap(6.h),
        Text(
          context.tr('dost_intro'),
          textAlign: TextAlign.center,
          style: ZType.bodySm.copyWith(color: ZaraiColors.matti),
        ),
        Gap(18.h),
        Text(context.tr('dost_try_asking'), style: ZType.label),
        Gap(8.h),
        for (final s in suggestions)
          Padding(
            padding: EdgeInsets.only(bottom: 8.h),
            child: ZPanel(
              onTap: () => onAsk(s),
              padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
              child: Row(
                children: [
                  Icon(ZIcons.help, size: 18.sp, color: ZaraiColors.nehar),
                  Gap(10.w),
                  Expanded(child: Text(s, style: ZType.bodySm)),
                ],
              ),
            ),
          ),
        Gap(8.h),
        Text(context.tr('dost_disclaimer'), style: ZType.caption, textAlign: TextAlign.center),
      ],
    );
  }
}

class _UserBubble extends StatelessWidget {
  final ChatMessage message;
  const _UserBubble({required this.message});

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerEnd,
    child: Container(
      constraints: BoxConstraints(maxWidth: 300.w),
      margin: EdgeInsets.only(bottom: 10.h),
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 10.h),
      decoration: const BoxDecoration(
        color: ZaraiColors.nehar,
        borderRadius: BorderRadiusDirectional.only(
          topStart: Radius.circular(16),
          topEnd: Radius.circular(16),
          bottomStart: Radius.circular(16),
          bottomEnd: Radius.circular(4),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message.byVoice) ...[Icon(ZIcons.mic, size: 14.sp, color: Colors.white70), Gap(6.w)],
          Flexible(
            child: Text(message.text, style: ZType.body.copyWith(color: Colors.white)),
          ),
        ],
      ),
    ),
  );
}

class _DostBubble extends StatelessWidget {
  final ChatMessage message;
  final void Function(DostAction) onAction;
  final VoidCallback onListen;
  const _DostBubble({required this.message, required this.onAction, required this.onListen});

  @override
  Widget build(BuildContext context) {
    final m = message;
    final offline = m.source == AnswerSource.offline || m.source == AnswerSource.rules;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        constraints: BoxConstraints(maxWidth: 330.w),
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsetsDirectional.fromSTEB(14.w, 10.h, 8.w, 4.h),
        decoration: BoxDecoration(
          color: ZaraiColors.surface,
          border: Border.all(color: ZaraiColors.rule),
          borderRadius: const BorderRadiusDirectional.only(
            topStart: Radius.circular(16),
            topEnd: Radius.circular(16),
            bottomStart: Radius.circular(4),
            bottomEnd: Radius.circular(16),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6.w,
              runSpacing: 4.h,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(ZIcons.bot, size: 16.sp, color: ZaraiColors.nehar),
                Text(
                  context.tr('dost_name'),
                  style: ZType.caption.copyWith(fontWeight: FontWeight.w700, color: ZaraiColors.nehar),
                ),
                if (offline)
                  ZStatusPill(label: context.tr('dost_offline_answer'), tone: ZTone.neutral, icon: ZIcons.offline),
              ],
            ),
            Gap(6.h),
            if (m.title != null) ...[Text(m.title!, style: ZType.h3.copyWith(color: ZaraiColors.nehar)), Gap(4.h)],
            Padding(
              padding: EdgeInsetsDirectional.only(end: 6.w),
              child: Text(m.text, style: ZType.body),
            ),
            if (m.keyPoints.isNotEmpty) ...[
              Gap(8.h),
              for (final p in m.keyPoints)
                Padding(
                  padding: EdgeInsetsDirectional.only(bottom: 4.h, end: 6.w),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: EdgeInsets.only(top: 3.h),
                        child: Icon(ZIcons.check, size: 15.sp, color: ZaraiColors.nehar),
                      ),
                      Gap(8.w),
                      Expanded(child: Text(p, style: ZType.bodySm)),
                    ],
                  ),
                ),
            ],
            if (m.actions.isNotEmpty) ...[
              Gap(8.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 6.h,
                children: [
                  for (final a in m.actions)
                    OutlinedButton.icon(
                      onPressed: () => onAction(a),
                      icon: Icon(_actionIcon(a.type), size: 18.sp),
                      label: Text(_actionLabel(context, a)),
                    ),
                ],
              ),
            ],
            if (m.sources.isNotEmpty) ...[
              Gap(8.h),
              Text('${context.tr('dost_sources')}: ${m.sources.map((s) => s.title).join(' · ')}', style: ZType.caption),
            ],
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton.icon(
                onPressed: onListen,
                icon: Icon(ZIcons.speaker, size: 18.sp),
                label: Text(context.tr('listen')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static IconData _actionIcon(DostActionType t) => switch (t) {
    DostActionType.openDiseaseScan => ZIcons.camera,
    DostActionType.openSoil => ZIcons.soil,
    DostActionType.openCropHub || DostActionType.openCropDashboard => ZIcons.crop,
    DostActionType.openPlantingAdvisor => ZIcons.calendar,
    DostActionType.addCrop => ZIcons.add,
    DostActionType.logTreatment => ZIcons.treatment,
    DostActionType.openMandi => ZIcons.market,
    DostActionType.openMarketRates => ZIcons.chart,
    DostActionType.openOrders => ZIcons.orders,
    DostActionType.openCommonQuestions => ZIcons.book,
  };

  /// Button text; actions without a crop use the `_any` label so the
  /// sentence never has an empty crop slot ("کی فصل شامل کریں").
  static String _actionLabel(BuildContext context, DostAction a) {
    final key = 'dost_act_${a.type.api}';
    if (a.crop == null) {
      final generic = context.tr('${key}_any');
      if (generic != '${key}_any') return generic;
    }
    return context.tr(key, {'crop': a.crop == null ? '' : context.trValue(a.crop!)}).trim();
  }
}

class _Typing extends StatelessWidget {
  const _Typing();

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: Semantics(
      label: context.tr('dost_thinking'),
      child: Container(
        margin: EdgeInsets.only(bottom: 10.h),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        decoration: BoxDecoration(
          color: ZaraiColors.surface,
          border: Border.all(color: ZaraiColors.rule),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ZDots(color: ZaraiColors.nehar, size: 6),
            Gap(10.w),
            Text(context.tr('dost_thinking'), style: ZType.caption),
          ],
        ),
      ),
    ),
  );
}

class _FollowUps extends StatelessWidget {
  final List<String> items;
  final void Function(String) onAsk;
  const _FollowUps({required this.items, required this.onAsk});

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8.w,
    runSpacing: 6.h,
    children: [for (final f in items) ActionChip(label: Text(f), onPressed: () => onAsk(f))],
  );
}

/// Big mic first (primary input for low-literacy users, SDS UI-4), then
/// the text field and Send.
class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final bool sending;
  final void Function(String, {bool byVoice}) onSend;
  const _Composer({required this.controller, required this.sending, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: ZaraiColors.surface,
        border: Border(top: BorderSide(color: ZaraiColors.rule)),
      ),
      padding: EdgeInsets.fromLTRB(10.w, 8.h, 10.w, 8.h + MediaQuery.paddingOf(context).bottom),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          VoiceMicButton(
            onTranscript: (t) async => onSend(t, byVoice: true),
            builder: (context, recording, busy, onTap) => Semantics(
              button: true,
              label: context.tr(recording ? 'tap_to_stop' : 'ask_by_voice'),
              child: InkWell(
                onTap: sending ? null : onTap,
                customBorder: const CircleBorder(),
                child: Container(
                  width: 56.w,
                  height: 56.w,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: recording ? ZaraiColors.blight : ZaraiColors.sarson,
                  ),
                  child: Center(
                    child: busy
                        ? const ZDots(color: ZaraiColors.sarsonInk, size: 5)
                        : Icon(
                            recording ? ZIcons.stop : ZIcons.mic,
                            color: recording ? Colors.white : ZaraiColors.sarsonInk,
                            size: 26.sp,
                          ),
                  ),
                ),
              ),
            ),
          ),
          Gap(10.w),
          Expanded(
            child: TextField(
              controller: controller,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (t) => onSend(t),
              style: ZType.body,
              decoration: InputDecoration(
                hintText: context.tr('ask_hint'),
                filled: true,
                fillColor: ZaraiColors.chuna,
                contentPadding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
              ),
            ),
          ),
          Gap(6.w),
          IconButton.filled(
            tooltip: context.tr('ask_send'),
            onPressed: sending ? null : () => onSend(controller.text),
            style: IconButton.styleFrom(backgroundColor: ZaraiColors.nehar, fixedSize: Size.square(48.w)),
            icon: Icon(ZIcons.send, color: Colors.white, size: 20.sp),
          ),
        ],
      ),
    );
  }
}

/// The offline FAQ (SDS Module 13 FE-2), now a sheet inside ZaraiDost.
Future<void> showCommonQuestions(BuildContext context, WidgetRef ref) {
  final urdu = Localizations.localeOf(context).languageCode == 'ur';
  return showZSheet(
    context,
    builder: (ctx) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.8),
      child: ListView(
        shrinkWrap: true,
        padding: EdgeInsets.fromLTRB(12.w, 0, 12.w, 24.h),
        children: [
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w, vertical: 6.h),
            child: Text(ctx.tr('common_questions'), style: ZType.h3),
          ),
          for (final e in faqEntries)
            Theme(
              data: Theme.of(ctx).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.symmetric(horizontal: 4.w),
                childrenPadding: EdgeInsets.fromLTRB(4.w, 0, 4.w, 10.h),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                title: Text(urdu ? e.questionUr : e.questionEn, style: ZType.label),
                children: [
                  Text(urdu ? e.answerUr : e.answerEn, style: ZType.bodySm),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton.icon(
                      onPressed: () =>
                          unawaited(speakAloud(ref.read(voiceServiceProvider), urdu ? e.answerUr : e.answerEn)),
                      icon: Icon(ZIcons.speaker, size: 18.sp),
                      label: Text(ctx.tr('listen')),
                    ),
                  ),
                ],
              ),
            ),
          Gap(8.h),
          Text(ctx.tr('faq_disclaimer'), style: ZType.caption),
        ],
      ),
    ),
  );
}
