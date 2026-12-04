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
import '../../support/providers/support_providers.dart';
import '../../support/screens/faq_screen.dart';
import '../../support/screens/support_screen.dart';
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
      case DostActionType.openSupport:
        push(const SupportScreen());
    }
  }

  /// "Connect with a support agent?" → yes (SDS Module 13 FR13.4).
  Future<void> _escalate() async {
    try {
      await ref.read(chatProvider.notifier).escalate();
      refreshSupportLists(ref.invalidate);
      _toBottom();
    } catch (e) {
      if (mounted) await showZErrorDialog(context, e, onRetry: _escalate);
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
                            if (m.fromUser)
                              _UserBubble(message: m)
                            else if (m.escalation)
                              _TicketNote(message: m)
                            else
                              _DostBubble(
                                message: m,
                                onAction: _run,
                                onListen: () => _speak(m.spoken),
                                onUnhelpful: () => ref.read(chatProvider.notifier).toggleUnhelpful(m.id),
                              ),
                          if (chat.sending) const _Typing(),
                          if (chat.offerEscalation || chat.escalating)
                            _EscalationCard(
                              busy: chat.escalating,
                              onYes: _escalate,
                              onNo: () => ref.read(chatProvider.notifier).dismissEscalation(),
                            )
                          else if (!chat.sending && lastReply != null && lastReply.followUps.isNotEmpty)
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
  final VoidCallback onUnhelpful;
  const _DostBubble({
    required this.message,
    required this.onAction,
    required this.onListen,
    required this.onUnhelpful,
  });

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
            Wrap(
              alignment: WrapAlignment.end,
              children: [
                // "Didn't help": two in a row offer a person (SDS FR13.4).
                if (!m.fallback)
                  TextButton.icon(
                    onPressed: onUnhelpful,
                    style: TextButton.styleFrom(
                      foregroundColor: m.unhelpful ? ZaraiColors.blight : ZaraiColors.matti,
                    ),
                    icon: Icon(m.unhelpful ? ZIcons.notOk : ZIcons.close, size: 16.sp),
                    label: Text(context.tr(m.unhelpful ? 'sup_not_helpful_marked' : 'sup_not_helpful')),
                  ),
                TextButton.icon(
                  onPressed: onListen,
                  icon: Icon(ZIcons.speaker, size: 18.sp),
                  label: Text(context.tr('listen')),
                ),
              ],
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
    DostActionType.openSupport => ZIcons.call,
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

/// The offline FAQ and help articles (SDS Module 13 FR13.2).
Future<void> showCommonQuestions(BuildContext context, WidgetRef ref) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => const HelpCenterScreen()));

/// "Connect with a support agent?" after two unresolved answers.
class _EscalationCard extends StatelessWidget {
  final bool busy;
  final VoidCallback onYes, onNo;
  const _EscalationCard({required this.busy, required this.onYes, required this.onNo});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 10.h),
    child: ZPanel(
      color: ZaraiColors.neharSoft,
      borderColor: ZaraiColors.nehar.withValues(alpha: 0.3),
      elevated: false,
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(ZIcons.call, size: 20.sp, color: ZaraiColors.neharDeep),
              Gap(8.w),
              Expanded(child: Text(context.tr('sup_escalate_q'), style: ZType.h3)),
            ],
          ),
          Gap(4.h),
          Text(context.tr('sup_escalate_body'), style: ZType.bodySm),
          Gap(12.h),
          Row(
            children: [
              Expanded(
                child: ZButton.secondary(label: context.tr('sup_escalate_no'), onPressed: busy ? null : onNo, height: 44.h),
              ),
              Gap(10.w),
              Expanded(
                child: ZButton(label: context.tr('sup_escalate_yes'), loading: busy, onPressed: onYes, height: 44.h),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// The ticket made from this chat (or the note that it waits for internet).
class _TicketNote extends StatelessWidget {
  final ChatMessage message;
  const _TicketNote({required this.message});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: 10.h),
    child: ZBanner(
      tone: message.ticket == null ? ZTone.warn : ZTone.good,
      icon: message.ticket == null ? ZIcons.offline : ZIcons.verified,
      message: message.text,
    ),
  );
}
