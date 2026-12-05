import 'package:zarailink_app/core/voice/intent_router.dart';
import 'package:zarailink_app/core/voice/voice_confirm.dart';
import 'package:zarailink_app/core/voice/offline_intent.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../core/voice/mandate_parser.dart';
import '../../../core/voice/voice_mic_button.dart';
import '../../../core/voice/voice_service.dart';
import '../../../shared/widgets/widgets.dart';
import '../../../core/constants/crop_regions.dart';
import '../../../core/constants/crops.dart';
import '../providers/listing_form_provider.dart';
import '../widgets/market_price_hint.dart';
import '../widgets/market_widgets.dart' show ListingCard, categoryLabel;

class Listingdetails extends ConsumerStatefulWidget {
  const Listingdetails({super.key});

  @override
  ConsumerState<Listingdetails> createState() => ListingState();
}

class ListingState extends ConsumerState<Listingdetails> {
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  final _reservation = TextEditingController();
  final _contact = TextEditingController();

  @override
  void dispose() {
    for (final c in [_quantity, _price, _reservation, _contact]) {
      c.dispose();
    }
    super.dispose();
  }

  ListingForm get _form => ListingForm(
        draft: ref.read(listingDraftProvider),
        quantity: _quantity.text,
        price: _price.text,
        reservation: _reservation.text,
        secondContact: _contact.text,
      );

  Future<void> _send({required bool publish}) async {
    final form = _form;
    final problem = validateListing(form, publish: publish);
    if (problem != null) {
      showZSnack(context, context.tr(problem, minQtyArgs), tone: ZTone.bad);
      return;
    }
    final submit = ref.read(listingSubmitProvider.notifier);
    final ok = publish ? await submit.publish(form) : await submit.saveDraft(form);
    if (!mounted) return;
    if (ok) {
      final said = publish ? submit.confirmationText : null;
      if (said != null) {
        // FR12.3: the farmer hears what ZaraiAgent will do, in their language.
        unawaited(speakAloud(ref.read(voiceServiceProvider), said));
        await showZAlert(context, title: context.tr('listing_published'), message: said, tone: ZTone.good);
        if (!mounted) return;
      } else {
        showZSnack(context, context.tr(publish ? 'listing_published' : 'draft_saved'), tone: ZTone.good);
      }
      Navigator.pop(context);
    } else {
      showZErrorDialog(
        context,
        ref.read(listingSubmitProvider).error ?? Exception(),
        onRetry: () => _send(publish: publish),
      );
    }
  }

  Future<void> _applyVoice(String transcript) async {
    if (matchIntent(transcript, allowed: const {VoiceIntent.guide}) != null) return speakGuide(context, 'guide_listing');
    final voice = ref.read(voiceServiceProvider);
    final d = parseMandate(transcript);
    final texts = ref.read(listingDraftProvider.notifier).applyVoice(d);
    if (texts == null) {
      showZSnack(context, '${context.tr('not_understood')}: $transcript');
      unawaited(speakAloud(voice, context.tr('say_again')));
      return;
    }
    if (texts.quantity != null) _quantity.text = texts.quantity!;
    if (texts.price != null) _price.text = texts.price!;
    if (texts.reservation != null) _reservation.text = texts.reservation!;
    final summary = mandateSummaryUrdu(d);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(summary, textDirection: TextDirection.rtl),
      duration: const Duration(seconds: 6),
    ));
    unawaited(speakAloud(voice, '$summary ${context.tr('check_and_post')}'));
  }

  /// No server: the on-phone model understands one choice at a time (crop,
  /// grade, mode); numbers still need typing.
  Future<void> _applyOffline(OfflineGuess? g) async {
    final voice = ref.read(voiceServiceProvider);
    if (g != null && g.likely && g.label == 'guide') return speakGuide(context, 'guide_listing');
    final set = g != null && g.likely ? ref.read(listingDraftProvider.notifier).applySpokenChoice(g.label) : null;
    if (set == null) {
      showZSnack(context, context.tr('voice_offline_choices'));
      unawaited(speakAloud(voice, context.tr('voice_offline_choices')));
      return;
    }
    final shown = set.startsWith('mode_') ? context.tr(set) : context.trValue(set);
    showZSnack(context, context.tr('voice_set', {'value': shown}), tone: ZTone.good);
  }

  /// The crop isn't grown in the chosen district: say where it is grown and
  /// let the farmer pick one of those, or clear the district to choose again.
  Future<void> _wrongRegion(ListingDraft d) async {
    final picked = await showDialog<String>(
      context: context,
      builder: (_) => _WrongRegionDialog(crop: d.crop, city: d.city!, province: d.province),
    );
    if (!mounted) return;
    final form = ref.read(listingDraftProvider.notifier);
    final now = ref.read(listingDraftProvider);
    // Something else changed while the dialog was open; leave it alone.
    if (now.crop != d.crop || now.city != d.city) return;
    if (picked != null) {
      form.setPlace(picked);
    } else {
      form.setCity(null);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(listingDraftProvider.select((d) => (d.crop, d.city)), (prev, next) {
      final d = ref.read(listingDraftProvider);
      if (d.wrongRegion) _wrongRegion(d);
    });
    final sending = ref.watch(listingSubmitProvider).isLoading;
    final fields = Listenable.merge([_quantity, _price, _reservation]);
    return ZScaffold(
      title: context.tr('create_listing'),
      body: ZScrollBody(
        padding: EdgeInsets.only(top: 8.h, bottom: 32.h),
        children: [
          _VoiceFill(onTranscript: _applyVoice, onOffline: _applyOffline),
          Gap(20.h),
          const _ProductSection(),
          Gap(14.h),
          _PricingSection(quantity: _quantity, price: _price),
          Gap(14.h),
          const _GradeSection(),
          Gap(14.h),
          const _PhotoSection(),
          Gap(14.h),
          const _PlaceSection(),
          Gap(14.h),
          _NegotiationSection(reservation: _reservation, contact: _contact),
          Gap(14.h),
          ListenableBuilder(listenable: fields, builder: (_, _) => _PreviewSection(form: _form)),
        ],
      ),
      bottomBar: ZBottomBar(
        above: ListenableBuilder(listenable: fields, builder: (_, _) => _Progress(form: _form)),
        children: [
          ZButton.secondary(
            label: context.tr('draft'),
            icon: ZIcons.notes,
            onPressed: sending ? null : () => _send(publish: false),
          ),
          ZButton(
            label: context.tr('post_listing'),
            icon: ZIcons.upload,
            loading: sending,
            onPressed: () => _send(publish: true),
          ),
        ],
      ),
    );
  }
}

/// The parts of the form that must be filled before posting, in order.
List<bool> _requiredSteps(ListingForm f) {
  final d = f.draft;
  return [
    d.category != null && d.crop.isNotEmpty,
    f.quantityMaund >= kMinListingMaund && f.priceValue > 0,
    d.city != null && !d.wrongRegion && d.harvestBy != null,
    if (d.agent) f.reservationValue > 0 && f.reservationValue <= f.priceValue,
  ];
}

/// How much of the form is ready, over the post button.
class _Progress extends ConsumerWidget {
  final ListingForm form;
  const _Progress({required this.form});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuild on draft changes too, not just typing.
    ref.watch(listingDraftProvider);
    final steps = _requiredSteps(form);
    final done = steps.where((s) => s).length;
    final ready = done == steps.length;
    return Row(
      children: [
        Icon(ready ? ZIcons.ok : ZIcons.list, size: 16.sp, color: ready ? ZaraiColors.healthy : ZaraiColors.matti),
        Gap(6.w),
        Expanded(
          flex: 3,
          child: Text(
            context.tr(ready ? 'mk_form_ready' : 'mk_form_progress', {'done': '$done', 'total': '${steps.length}'}),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ZType.caption.copyWith(
              height: 1.4,
              fontWeight: FontWeight.w600,
              color: ready ? ZaraiColors.healthy : ZaraiColors.ink,
            ),
          ),
        ),
        Gap(10.w),
        Expanded(
          flex: 2,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: steps.isEmpty ? 0 : done / steps.length),
              duration: const Duration(milliseconds: 300),
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 6,
                backgroundColor: ZaraiColors.chunaDeep,
                color: ready ? ZaraiColors.healthy : ZaraiColors.nehar,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A numbered panel for one part of the form: coloured icon, step number and
/// title, and a green tick once that part is filled.
class _Section extends StatelessWidget {
  final int step;
  final IconData icon;
  final Color color;
  final String title;
  final String? subtitle;
  final bool done;
  final Widget child;
  const _Section({
    required this.step,
    required this.icon,
    required this.color,
    required this.title,
    this.subtitle,
    this.done = false,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      padding: EdgeInsets.all(16.w),
      borderColor: done ? ZaraiColors.healthy.withValues(alpha: 0.35) : const Color(0xFFEDEFF3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ZIconDisc(icon: icon, color: color, size: 40),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr('mk_step', {'n': '$step'}),
                      style: ZType.caption.copyWith(height: 1.3, fontWeight: FontWeight.w700, color: color),
                    ),
                    Text(title, style: ZType.h3.copyWith(height: 1.4)),
                    if (subtitle != null) Text(subtitle!, style: ZType.caption.copyWith(height: 1.4)),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                child: done
                    ? Container(
                        key: const ValueKey('done'),
                        width: 26.w,
                        height: 26.w,
                        decoration: const BoxDecoration(color: ZaraiColors.healthy, shape: BoxShape.circle),
                        child: Icon(ZIcons.check, size: 15.sp, color: Colors.white),
                      )
                    : const SizedBox(key: ValueKey('todo')),
              ),
            ],
          ),
          Padding(
            padding: EdgeInsets.symmetric(vertical: 14.h),
            child: const Divider(height: 1),
          ),
          child,
        ],
      ),
    );
  }
}

/// Fill the form by speaking: the lead card, with the mic button in marigold
/// (red while listening).
class _VoiceFill extends StatelessWidget {
  final Future<void> Function(String) onTranscript;
  final Future<void> Function(OfflineGuess?) onOffline;
  const _VoiceFill({required this.onTranscript, required this.onOffline});

  @override
  Widget build(BuildContext context) {
    return ZGradientCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46.w,
                height: 46.w,
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.16), shape: BoxShape.circle),
                child: Icon(ZIcons.mic, color: Colors.white, size: 22.sp),
              ),
              Gap(12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr('mk_voice_title'), style: ZType.h3.copyWith(color: ZGradientCard.onCard, height: 1.4)),
                    Gap(2.h),
                    Text(
                      context.tr('voice_fill_hint'),
                      style: ZType.caption.copyWith(color: ZGradientCard.onCardMuted, height: 1.55),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Gap(14.h),
          // long press on the mic: hear what this form needs and how to say it
          GestureDetector(
            onLongPress: () => speakGuide(context, 'guide_listing'),
            child: VoiceMicButton(
            onTranscript: onTranscript,
            offlineLabels: {...spokenChoiceLabels, 'guide'},
            onOffline: onOffline,
            offlineFirst: false,
            builder: (context, recording, busy, onTap) {
              final bg = recording ? ZaraiColors.blight : ZaraiColors.sarson;
              final fg = recording ? Colors.white : ZaraiColors.sarsonInk;
              return SizedBox(
                height: 50.h,
                child: TextButton(
                  onPressed: busy ? null : onTap,
                  style: TextButton.styleFrom(
                    backgroundColor: bg,
                    disabledBackgroundColor: bg,
                    foregroundColor: fg,
                    shape: const StadiumBorder(),
                  ),
                  child: busy
                      ? ZDots(color: fg, size: 6)
                      : Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(recording ? ZIcons.stop : ZIcons.mic, size: 20.sp, color: fg),
                            Gap(8.w),
                            Flexible(
                              child: Text(
                                context.tr(recording ? 'tap_to_stop' : 'voice_fill'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ZType.label.copyWith(fontSize: 16.sp, height: 1.5, color: fg, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                ),
              );
            },
          )),
        ],
      ),
    );
  }
}

/// The listing as buyers will see it in the market, updated as the form fills.
class _PreviewSection extends ConsumerWidget {
  final ListingForm form;
  const _PreviewSection({required this.form});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(listingDraftProvider);
    final f = ListingForm(draft: d, quantity: form.quantity, price: form.price, reservation: form.reservation);
    return ZPanel(
      color: ZaraiColors.selectedTint,
      borderColor: ZaraiColors.neharSoft,
      elevated: false,
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(ZIcons.eye, size: 18.sp, color: ZaraiColors.neharDeep),
              Gap(8.w),
              Expanded(
                child: Text(
                  context.tr('mk_preview'),
                  style: ZType.label.copyWith(color: ZaraiColors.neharDeep),
                ),
              ),
            ],
          ),
          Text(context.tr('mk_preview_sub'), style: ZType.caption.copyWith(height: 1.45)),
          Gap(12.h),
          if (d.crop.isEmpty)
            ZBanner(tone: ZTone.neutral, icon: ZIcons.crop, message: context.tr('select_category_first'))
          else
            ListingCard(
              crop: d.crop,
              image: d.photos.isEmpty ? null : FileImage(d.photos.first),
              quantityMaund: f.quantityMaund,
              pricePerMaund: f.priceValue,
              grade: d.grade,
              place: d.city == null ? null : context.trValue(d.city!),
              badges: ZStatusPill(
                label: context.trValue(d.agent ? 'ZaraiAgent' : 'Manual'),
                tone: d.agent ? ZTone.brand : ZTone.neutral,
                icon: d.agent ? ZIcons.bot : ZIcons.user,
              ),
            ),
        ],
      ),
    );
  }
}

class _ProductSection extends ConsumerWidget {
  const _ProductSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(listingDraftProvider);
    final form = ref.read(listingDraftProvider.notifier);
    return _Section(
      step: 1,
      icon: ZIcons.crop,
      color: ZaraiColors.nehar,
      done: d.category != null && d.crop.isNotEmpty,
      title: context.tr('product_details'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('category'), style: ZType.label),
          Gap(8.h),
          ZChoiceChips<String>(
            options: listingCategories,
            selected: d.category,
            labelOf: (c) => categoryLabel(context, c),
            onSelected: form.setCategory,
          ),
          Gap(14.h),
          if (d.category == null)
            ZBanner(tone: ZTone.neutral, message: context.tr('select_category_first'))
          else ...[
            Text(context.tr('select_crop'), style: ZType.label),
            Gap(8.h),
            ZGrid(
              minTileWidth: 88,
              maxColumns: 6,
              spacing: 8,
              children: [
                for (final c in d.crops)
                  _CropTile(crop: c, selected: d.crop == c.name, onTap: () => form.setCrop(c.name)),
              ],
            ),
            if (d.crops.any((c) => c.diseaseCheck)) ...[
              Gap(10.h),
              Row(
                children: [
                  const _DiseaseMark(),
                  Gap(8.w),
                  Expanded(child: Text(context.tr('disease_check_hint'), style: ZType.caption)),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

/// A crop in its own colour: tinted tile, coloured disc with the crop icon.
class _CropTile extends StatelessWidget {
  final CropInfo crop;
  final bool selected;
  final VoidCallback onTap;
  const _CropTile({required this.crop, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tint = Color.lerp(crop.color, Colors.white, 0.86)!;
    return Semantics(
      selected: selected,
      button: true,
      label: context.trValue(crop.name),
      child: ZPanel(
        onTap: onTap,
        color: selected ? tint : Colors.white,
        borderColor: selected ? crop.color : ZaraiColors.rule,
        borderWidth: selected ? 2 : 1,
        padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 6.w),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 42.w,
                  height: 42.w,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: selected ? crop.color : tint, shape: BoxShape.circle),
                  child: crop.glyph(22.sp, color: selected ? Colors.white : crop.color),
                ),
                Gap(6.h),
                Text(
                  context.trValue(crop.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: ZType.caption.copyWith(
                    color: ZaraiColors.ink,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
            if (crop.diseaseCheck) const PositionedDirectional(top: -4, end: -2, child: _DiseaseMark()),
          ],
        ),
      ),
    );
  }
}

/// Small leaf mark: this crop can also be checked for disease.
class _DiseaseMark extends StatelessWidget {
  const _DiseaseMark();

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: context.tr('disease_check_badge'),
      child: Container(
        width: 20.w,
        height: 20.w,
        decoration: BoxDecoration(
          color: ZaraiColors.healthy,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
        ),
        child: Icon(ZIcons.disease, size: 10.sp, color: Colors.white),
      ),
    );
  }
}

class _PricingSection extends ConsumerWidget {
  final TextEditingController quantity, price;
  const _PricingSection({required this.quantity, required this.price});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unit = ref.watch(listingDraftProvider.select((d) => d.unit));
    final crop = ref.watch(listingDraftProvider.select((d) => d.crop));
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))];
    return ListenableBuilder(
      listenable: Listenable.merge([quantity, price]),
      builder: (context, _) {
        final f = ListingForm(draft: ref.read(listingDraftProvider), quantity: quantity.text, price: price.text, reservation: '');
        return _section(context, ref, unit, crop, digits, done: _requiredSteps(f)[1]);
      },
    );
  }

  Widget _section(BuildContext context, WidgetRef ref, String unit, String crop, List<TextInputFormatter> digits,
      {required bool done}) {
    return _Section(
      step: 2,
      icon: ZIcons.price,
      color: ZaraiColors.harvest,
      done: done,
      title: context.tr('qty_pricing'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                flex: 3,
                child: ZField(
                  label: context.tr('available_qty'),
                  controller: quantity,
                  hint: '100',
                  icon: ZIcons.weight,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: digits,
                  textDirection: TextDirection.ltr,
                ),
              ),
              Gap(10.w),
              Expanded(
                flex: 2,
                child: ZDropdown<String>(
                  label: ' ',
                  value: unit,
                  items: listingUnits,
                  itemLabel: context.trValue,
                  onChanged: ref.read(listingDraftProvider.notifier).setUnit,
                ),
              ),
            ],
          ),
          Gap(6.h),
          Text(context.tr('min_qty_help', minQtyArgs), style: ZType.caption),
          Gap(14.h),
          // Asking price is always per maund (the unit only applies to quantity),
          // and so is the market price shown here.
          if (crop.isNotEmpty) ...[
            MarketPriceHint(crop: crop, price: price),
            Gap(10.h),
          ],
          ZField(
            label: context.tr('asking_price'),
            controller: price,
            hint: '4200',
            helper: context.tr('asking_price_help'),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: digits,
            textDirection: TextDirection.ltr,
            prefix: Padding(
              padding: EdgeInsetsDirectional.only(start: 14.w, end: 8.w, top: 14.h),
              child: Text(context.tr('rs'), style: ZType.label),
            ),
          ),
        ],
      ),
    );
  }
}

class _GradeSection extends ConsumerWidget {
  const _GradeSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final grade = ref.watch(listingDraftProvider.select((d) => d.grade));
    const icons = {'Premium': ZIcons.star, 'Standard': ZIcons.verified, 'Economy': ZIcons.package};
    const colors = {'Premium': ZaraiColors.wheat, 'Standard': ZaraiColors.leaf, 'Economy': ZaraiColors.soil};
    return _Section(
      step: 3,
      icon: ZIcons.grade,
      color: ZaraiColors.wheat,
      done: true,
      title: context.tr('quality_grade'),
      child: Column(
        children: [
          for (final g in qualityGrades) ...[
            ZChoiceCard(
              icon: icons[g]!,
              color: colors[g]!,
              title: context.trValue(g),
              subtitle: context.tr('grade_desc_$g'),
              selected: grade == g,
              onTap: () => ref.read(listingDraftProvider.notifier).setGrade(g),
            ),
            if (g != qualityGrades.last) Gap(8.h),
          ],
        ],
      ),
    );
  }
}

class _PhotoSection extends ConsumerWidget {
  const _PhotoSection();

  void _add(BuildContext context, WidgetRef ref) {
    showZSheet<void>(
      context,
      builder: (ctx) => ZPage(
        padding: EdgeInsets.only(bottom: 20.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(ctx.tr('image_source'), style: ZType.h3),
            Gap(14.h),
            Row(
              children: [
                Expanded(
                  child: ZButton(
                    label: ctx.tr('camera'),
                    icon: ZIcons.camera,
                    onPressed: () {
                      Navigator.pop(ctx);
                      ref.read(listingDraftProvider.notifier).addPhoto(ImageSource.camera);
                    },
                  ),
                ),
                Gap(10.w),
                Expanded(
                  child: ZButton.secondary(
                    label: ctx.tr('gallery'),
                    icon: ZIcons.gallery,
                    onPressed: () {
                      Navigator.pop(ctx);
                      ref.read(listingDraftProvider.notifier).addPhoto(ImageSource.gallery);
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(listingDraftProvider.select((d) => d.photos));
    final size = 96.w;
    return _Section(
      step: 4,
      icon: ZIcons.camera,
      color: ZaraiColors.sky,
      done: photos.isNotEmpty,
      subtitle: context.tr('mk_photos_count', {'n': '${photos.length}', 'max': '$maxListingPhotos'}),
      title: context.tr('photos'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('photo_tip'), style: ZType.caption),
          Gap(10.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (var i = 0; i < photos.length; i++)
                Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(ZaraiRadius.card),
                      child: Image.file(photos[i], width: size, height: size, fit: BoxFit.cover),
                    ),
                    // The first photo is the one buyers see in the market list.
                    if (i == 0)
                      PositionedDirectional(
                        start: 6,
                        bottom: 6,
                        child: Container(
                          padding: EdgeInsets.symmetric(horizontal: 7.w, vertical: 1.h),
                          decoration: BoxDecoration(
                            color: ZaraiColors.sarson,
                            borderRadius: BorderRadius.circular(ZaraiRadius.chip),
                          ),
                          child: Text(
                            context.tr('mk_cover'),
                            style: ZType.caption.copyWith(
                              fontSize: 10.sp,
                              height: 1.5,
                              fontWeight: FontWeight.w700,
                              color: ZaraiColors.sarsonInk,
                            ),
                          ),
                        ),
                      ),
                    PositionedDirectional(
                      top: 2,
                      end: 2,
                      child: IconButton.filled(
                        tooltip: context.tr('remove_photo'),
                        visualDensity: VisualDensity.compact,
                        style: IconButton.styleFrom(backgroundColor: Colors.black54),
                        onPressed: () => ref.read(listingDraftProvider.notifier).removePhoto(i),
                        icon: Icon(ZIcons.close, size: 14.sp, color: Colors.white),
                      ),
                    ),
                  ],
                ),
              if (photos.length < maxListingPhotos)
                Semantics(
                  button: true,
                  label: context.tr('add_photo'),
                  child: InkWell(
                    onTap: () => _add(context, ref),
                    borderRadius: BorderRadius.circular(ZaraiRadius.card),
                    child: Container(
                      width: size,
                      height: size,
                      padding: EdgeInsets.all(6.w),
                      decoration: BoxDecoration(
                        color: ZaraiColors.selectedTint,
                        borderRadius: BorderRadius.circular(ZaraiRadius.card),
                        border: Border.all(color: ZaraiColors.nehar.withValues(alpha: 0.4), width: 1.5),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 36.w,
                            height: 36.w,
                            decoration: const BoxDecoration(color: ZaraiColors.nehar, shape: BoxShape.circle),
                            child: Icon(ZIcons.add, color: Colors.white, size: 20.sp),
                          ),
                          Gap(6.h),
                          Text(
                            context.tr('add_photo'),
                            maxLines: 2,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.ellipsis,
                            style: ZType.caption.copyWith(
                              fontSize: 11.sp,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: ZaraiColors.neharDeep,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlaceSection extends ConsumerWidget {
  const _PlaceSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(listingDraftProvider);
    final form = ref.read(listingDraftProvider.notifier);
    final date = d.harvestBy;
    final dateText = date == null ? '' : MaterialLocalizations.of(context).formatMediumDate(date);
    return _Section(
      step: 5,
      icon: ZIcons.location,
      color: ZaraiColors.berry,
      done: d.city != null && !d.wrongRegion && d.harvestBy != null,
      title: context.tr('location_expiry'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZDropdown<String>(
            key: ValueKey('p-${d.province}'),
            label: context.tr('province_area'),
            hint: context.tr('select_province_s'),
            value: d.province,
            items: listingCities.keys.toList(),
            itemLabel: context.trValue,
            onChanged: form.setProvince,
          ),
          Gap(14.h),
          ZDropdown<String>(
            key: ValueKey('c-${d.province}-${d.city}'),
            label: context.tr('city_district'),
            hint: context.tr('city_hint'),
            icon: ZIcons.location,
            value: d.city,
            items: d.cities,
            itemLabel: context.trValue,
            onChanged: form.setCity,
          ),
          if (d.crop.isNotEmpty && hasOwnFigures(d.crop)) ...[
            Gap(8.h),
            Text(
              context.tr('region_hint', {
                'crop': context.trValue(d.crop),
                'places': _places(context, suggestedDistricts(d.crop, province: d.province, limit: 4)),
              }),
              style: ZType.caption,
            ),
          ],
          Gap(14.h),
          ZField(
            key: ValueKey(dateText),
            label: context.tr('harvest_deadline'),
            initialValue: dateText,
            hint: context.tr('pick_date'),
            icon: ZIcons.calendar,
            readOnly: true,
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                firstDate: now.add(const Duration(days: 1)),
                initialDate: date ?? now.add(const Duration(days: 7)),
                lastDate: DateTime(2100),
              );
              if (picked != null) form.setHarvestBy(picked);
            },
            suffix: date == null
                ? null
                : IconButton(
                    onPressed: () => form.setHarvestBy(null),
                    icon: Icon(ZIcons.close, size: 18.sp, color: ZaraiColors.matti),
                  ),
          ),
        ],
      ),
    );
  }
}

/// District names in the app's language, in a list.
String _places(BuildContext context, List<String> districts) => districts
    .map(context.trValue)
    .join(Localizations.localeOf(context).languageCode == 'ur' ? '، ' : ', ');

class _WrongRegionDialog extends StatelessWidget {
  final String crop, city, province;
  const _WrongRegionDialog({required this.crop, required this.city, required this.province});

  @override
  Widget build(BuildContext context) {
    final cropName = context.trValue(crop);
    final places = suggestedDistricts(crop, province: province);
    return AlertDialog(
      icon: Container(
        width: 52.w,
        height: 52.w,
        decoration: BoxDecoration(color: ZTone.warn.fill, shape: BoxShape.circle),
        child: Icon(ZIcons.location, size: 26.sp, color: ZTone.warn.ink),
      ),
      title: Text(
        context.tr('region_title', {'crop': cropName, 'city': context.trValue(city)}),
        textAlign: TextAlign.center,
        style: ZType.h3,
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('region_body', {'crop': cropName}),
            textAlign: TextAlign.center,
            style: ZType.body.copyWith(color: ZaraiColors.ink),
          ),
          Gap(14.h),
          Text(context.tr('region_pick'), style: ZType.label),
          Gap(8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: [
              for (final p in places)
                ActionChip(
                  avatar: Icon(ZIcons.location, size: 16.sp, color: ZaraiColors.nehar),
                  // Name the province too when the district is in another one.
                  label: Text(provinceOf(p) == province
                      ? context.trValue(p)
                      : '${context.trValue(p)} (${context.trValue(provinceOf(p)!)})'),
                  onPressed: () => Navigator.pop(context, p),
                ),
            ],
          ),
        ],
      ),
      actionsPadding: EdgeInsets.fromLTRB(16.w, 0, 16.w, 16.h),
      actions: [
        ZButton.secondary(
          label: context.tr('region_other_city'),
          onPressed: () => Navigator.pop(context),
          height: 46.h,
        ),
      ],
    );
  }
}

class _NegotiationSection extends ConsumerWidget {
  final TextEditingController reservation;
  final TextEditingController contact;
  const _NegotiationSection({required this.reservation, required this.contact});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(listingDraftProvider);
    final form = ref.read(listingDraftProvider.notifier);
    final manual = ZChoiceCard(
      icon: ZIcons.user,
      color: ZaraiColors.sky,
      title: context.tr('manual'),
      subtitle: context.tr('manual_desc'),
      selected: !d.agent,
      onTap: () => form.setAgent(false),
    );
    final agent = ZChoiceCard(
      icon: ZIcons.bot,
      title: context.tr('agent_title'),
      subtitle: context.tr('agent_desc'),
      selected: d.agent,
      onTap: () => form.setAgent(true),
    );
    return ListenableBuilder(
      listenable: reservation,
      builder: (context, _) => _section(context, d, form, manual, agent),
    );
  }

  Widget _section(BuildContext context, ListingDraft d, ListingDraftNotifier form, Widget manual, Widget agent) {
    final r = double.tryParse(reservation.text.trim()) ?? 0;
    return _Section(
      step: 6,
      icon: ZIcons.deal,
      color: ZaraiColors.leaf,
      done: !d.agent || r > 0,
      title: context.tr('negotiation_mode'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, box) => box.maxWidth < 460
                ? Column(children: [manual, Gap(8.h), agent])
                : IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [Expanded(child: manual), Gap(10.w), Expanded(child: agent)],
                    ),
                  ),
          ),
          if (d.agent) ...[
            Gap(14.h),
            ZBanner(tone: ZTone.brand, icon: ZIcons.bot, message: context.tr('agent_info')),
            Gap(14.h),
            ZField(
              label: context.tr('min_price_label'),
              controller: reservation,
              hint: '0',
              helper: context.tr('min_price_help'),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))],
              textDirection: TextDirection.ltr,
              prefix: Padding(
                padding: EdgeInsetsDirectional.only(start: 14.w, end: 8.w, top: 14.h),
                child: Text(context.tr('rs'), style: ZType.label),
              ),
            ),
            Gap(6.h),
            _Toggle(
              label: context.tr('auto_accept'),
              subtitle: context.tr('auto_accept_desc'),
              value: d.autoAccept,
              onChanged: form.setAutoAccept,
            ),
            Gap(6.h),
            ZField(
              label: context.tr('second_contact'),
              controller: contact,
              hint: '03001234567',
              helper: context.tr('second_contact_help'),
              icon: ZIcons.phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9+ -]'))],
              textDirection: TextDirection.ltr,
            ),
          ],
          // Split orders apply in both modes.
          _Toggle(
            label: context.tr('split_orders'),
            subtitle: context.tr('split_orders_desc'),
            value: d.splitOrders,
            onChanged: form.setSplit,
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  final String label, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _Toggle({required this.label, required this.subtitle, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      value: value,
      onChanged: onChanged,
      activeTrackColor: ZaraiColors.nehar,
      title: Text(label, style: ZType.label),
      subtitle: Text(subtitle, style: ZType.caption),
    );
  }
}
