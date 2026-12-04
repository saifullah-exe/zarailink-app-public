import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../../../shared/widgets/widgets.dart';
import '../../crop/models/crop_models.dart' show newUuid;
import '../../profile/providers/account_provider.dart';
import '../models/support_models.dart';
import '../providers/support_providers.dart';
import '../widgets/support_widgets.dart';

/// Send feedback (bug / feature / general, SDS FR13.1) or, with [callback],
/// ask the support team to phone back (FR13.3). Both may carry a
/// screenshot; without internet the request is saved and sent later.
class FeedbackFormScreen extends ConsumerStatefulWidget {
  final bool callback;
  final FeedbackCategory initialCategory;
  const FeedbackFormScreen({super.key, this.callback = false, this.initialCategory = FeedbackCategory.bug});

  @override
  ConsumerState<FeedbackFormScreen> createState() => _FeedbackFormScreenState();
}

class _FeedbackFormScreenState extends ConsumerState<FeedbackFormScreen> {
  final _title = TextEditingController();
  final _details = TextEditingController();
  late FeedbackCategory _category = widget.callback ? FeedbackCategory.support : widget.initialCategory;
  XFile? _shot;
  String? _titleError;
  bool _sending = false;

  @override
  void dispose() {
    _title.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _pickShot() async {
    final img = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1600, imageQuality: 80);
    if (img == null || !mounted) return;
    if (await img.length() > FeedbackLimits.screenshotMaxBytes) {
      if (mounted) showZSnack(context, context.tr('sup_shot_big'), tone: ZTone.bad);
      return;
    }
    setState(() => _shot = img);
  }

  /// Spoken words are added to what is already written.
  Future<void> _dictate(String words) async {
    final w = words.trim();
    if (w.isEmpty) return;
    final now = _details.text.trimRight();
    setState(() => _details.text = now.isEmpty ? w : '$now $w');
    if (_title.text.trim().isEmpty) {
      // A spoken sentence also gives the title, so one tap is enough.
      _title.text = w.length > 80 ? '${w.substring(0, 79)}…' : w;
    }
  }

  Future<void> _submit() async {
    final draft = FeedbackDraft.build(
      localId: newUuid(),
      category: _category,
      title: _title.text,
      description: _details.text,
      screenshotPath: _shot?.path,
    );
    if (draft == null) {
      setState(() => _titleError = context.tr('sup_title_short'));
      return;
    }
    setState(() {
      _titleError = null;
      _sending = true;
    });
    try {
      final outcome = await ref.read(supportRepositoryProvider).submit(draft);
      refreshSupportLists(ref.invalidate);
      if (!mounted) return;
      switch (outcome) {
        case Sent(:final item):
          await showZAlert(
            context,
            tone: ZTone.good,
            title: context.tr(widget.callback ? 'sup_cb_sent_title' : 'sup_sent_title'),
            message: context.tr(widget.callback ? 'sup_cb_sent_body' : 'sup_sent_body', {'ticket': item.ticketNo}),
          );
        case Queued():
          await showZAlert(
            context,
            tone: ZTone.info,
            title: context.tr('sup_saved_title'),
            message: context.tr('sup_saved_body'),
          );
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) await showZErrorDialog(context, e);
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final phone = ref.watch(accountProvider).valueOrNull?.phone;
    return ZScaffold(
      title: context.tr(widget.callback ? 'sup_callback' : 'sup_feedback'),
      bottomBar: ZBottomBar(
        children: [ZButton(label: context.tr('send'), icon: ZIcons.send, loading: _sending, onPressed: _submit)],
      ),
      body: ZScrollBody(
        children: [
          if (widget.callback) ...[
            const SupportHoursCard(),
            Gap(12.h),
            ZBanner(
              tone: ZTone.info,
              icon: ZIcons.phone,
              message: phone == null
                  ? context.tr('sup_cb_phone_unknown')
                  : context.tr('sup_cb_phone', {'phone': phone}),
            ),
          ] else ...[
            Text(context.tr('sup_cat_q'), style: ZType.label),
            Gap(8.h),
            ZChoiceChips<FeedbackCategory>(
              options: const [FeedbackCategory.bug, FeedbackCategory.feature, FeedbackCategory.general],
              selected: _category,
              labelOf: (c) => context.tr('sup_cat_${c.api}'),
              onSelected: (c) => setState(() => _category = c),
            ),
          ],
          Gap(16.h),
          ZField(
            label: context.tr(widget.callback ? 'sup_cb_topic' : 'sup_fb_title'),
            hint: context.tr(widget.callback ? 'sup_cb_topic_hint' : 'sup_fb_title_hint_${_category.api}'),
            controller: _title,
            maxLength: 120,
            errorText: _titleError,
            textInputAction: TextInputAction.next,
          ),
          Gap(8.h),
          ZField(
            label: context.tr('sup_fb_details'),
            hint: context.tr('sup_fb_details_hint'),
            controller: _details,
            maxLines: 5,
            maxLength: FeedbackLimits.descriptionMax,
          ),
          Gap(8.h),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: VoiceMicButton(label: context.tr('sup_speak'), onTranscript: _dictate),
          ),
          Gap(16.h),
          Text(context.tr('sup_shot'), style: ZType.label),
          Text(context.tr('sup_shot_hint'), style: ZType.caption),
          Gap(8.h),
          if (_shot == null)
            OutlinedButton.icon(
              onPressed: _pickShot,
              icon: Icon(ZIcons.gallery, size: 18.sp),
              label: Text(context.tr('sup_shot_add')),
            )
          else
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(ZaraiRadius.card),
                  child: Image.file(File(_shot!.path), height: 180.h, width: double.infinity, fit: BoxFit.cover),
                ),
                PositionedDirectional(
                  top: 6,
                  end: 6,
                  child: IconButton.filled(
                    tooltip: context.tr('sup_shot_remove'),
                    style: IconButton.styleFrom(backgroundColor: Colors.black54),
                    onPressed: () => setState(() => _shot = null),
                    icon: Icon(ZIcons.close, color: Colors.white, size: 18.sp),
                  ),
                ),
              ],
            ),
          Gap(16.h),
          Text(context.tr('sup_offline_note'), style: ZType.caption),
        ],
      ),
    );
  }
}
