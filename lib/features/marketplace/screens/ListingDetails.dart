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
import '../../../core/constants/crops.dart';
import '../providers/listing_form_provider.dart';
import '../widgets/market_widgets.dart' show categoryLabel;

class Listingdetails extends ConsumerStatefulWidget {
  const Listingdetails({super.key});

  @override
  ConsumerState<Listingdetails> createState() => ListingState();
}

class ListingState extends ConsumerState<Listingdetails> {
  final _quantity = TextEditingController();
  final _price = TextEditingController();
  final _reservation = TextEditingController();
  final _city = TextEditingController();

  @override
  void dispose() {
    for (final c in [_quantity, _price, _reservation, _city]) {
      c.dispose();
    }
    super.dispose();
  }

  ListingForm get _form => ListingForm(
        draft: ref.read(listingDraftProvider),
        quantity: _quantity.text,
        price: _price.text,
        reservation: _reservation.text,
        city: _city.text,
      );

  Future<void> _send({required bool publish}) async {
    final form = _form;
    final problem = validateListing(form, publish: publish);
    if (problem != null) {
      showZSnack(context, context.tr(problem), tone: ZTone.bad);
      return;
    }
    final submit = ref.read(listingSubmitProvider.notifier);
    final ok = publish ? await submit.publish(form) : await submit.saveDraft(form);
    if (!mounted) return;
    if (ok) {
      showZSnack(context, context.tr(publish ? 'listing_published' : 'draft_saved'), tone: ZTone.good);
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

  @override
  Widget build(BuildContext context) {
    final sending = ref.watch(listingSubmitProvider).isLoading;
    return ZScaffold(
      title: context.tr('create_listing'),
      actions: [
        TextButton(
          onPressed: sending ? null : () => _send(publish: false),
          child: Text(context.tr('draft')),
        ),
      ],
      body: ZScrollBody(
        children: [
          _VoiceFill(onTranscript: _applyVoice),
          Gap(16.h),
          const _ProductSection(),
          Gap(16.h),
          _PricingSection(quantity: _quantity, price: _price),
          Gap(16.h),
          const _GradeSection(),
          Gap(16.h),
          const _PhotoSection(),
          Gap(16.h),
          _PlaceSection(city: _city),
          Gap(16.h),
          _NegotiationSection(reservation: _reservation),
        ],
      ),
      bottomBar: ZBottomBar(
        children: [
          ZButton(label: context.tr('post_listing'), loading: sending, onPressed: () => _send(publish: true)),
        ],
      ),
    );
  }
}

/// A titled panel for one part of the form.
class _Section extends StatelessWidget {
  final String title;
  final Widget child;
  const _Section({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      padding: EdgeInsets.all(16.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Text(title, style: ZType.h3), Gap(12.h), child],
      ),
    );
  }
}

class _VoiceFill extends StatelessWidget {
  final Future<void> Function(String) onTranscript;
  const _VoiceFill({required this.onTranscript});

  @override
  Widget build(BuildContext context) {
    return ZPanel(
      color: ZaraiColors.selectedTint,
      borderColor: ZaraiColors.neharSoft,
      padding: EdgeInsets.all(14.w),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(context.tr('voice_fill_hint'), style: ZType.bodySm),
          Gap(10.h),
          VoiceMicButton(
            onTranscript: onTranscript,
            builder: (context, recording, busy, onTap) => ZButton(
              kind: recording ? ZButtonKind.danger : ZButtonKind.primary,
              label: context.tr(recording ? 'tap_to_stop' : 'voice_fill'),
              icon: recording ? ZIcons.stop : ZIcons.mic,
              loading: busy,
              onPressed: onTap,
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
    final digits = [FilteringTextInputFormatter.allow(RegExp(r'^\d{0,7}(\.\d{0,2})?'))];
    return _Section(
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
          Gap(14.h),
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
    final size = 84.w;
    return _Section(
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
                      decoration: BoxDecoration(
                        color: ZaraiColors.chuna,
                        borderRadius: BorderRadius.circular(ZaraiRadius.card),
                        border: Border.all(color: ZaraiColors.nehar.withValues(alpha: 0.4), width: 1.5),
                      ),
                      child: Icon(ZIcons.camera, color: ZaraiColors.nehar, size: 26.sp),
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
  final TextEditingController city;
  const _PlaceSection({required this.city});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(listingDraftProvider);
    final form = ref.read(listingDraftProvider.notifier);
    final date = d.harvestBy;
    final dateText = date == null ? '' : MaterialLocalizations.of(context).formatMediumDate(date);
    return _Section(
      title: context.tr('location_expiry'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ZDropdown<String>(
            label: context.tr('province'),
            hint: context.tr('select_province_s'),
            value: d.province,
            items: listingProvinces,
            itemLabel: context.trValue,
            onChanged: form.setProvince,
          ),
          Gap(14.h),
          ZField(label: context.tr('city_district'), controller: city, hint: context.tr('city_hint'), icon: ZIcons.location),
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

class _NegotiationSection extends ConsumerWidget {
  final TextEditingController reservation;
  const _NegotiationSection({required this.reservation});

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
      title: 'ZaraiAgent',
      subtitle: context.tr('agent_desc'),
      selected: d.agent,
      onTap: () => form.setAgent(true),
    );
    return _Section(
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
