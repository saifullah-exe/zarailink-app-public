import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/l10n/app_strings.dart';
import '../../../shared/widgets/widgets.dart';
import '../models/soil_models.dart';

/// FR2.3 colours: green = Optimal, amber = Medium, red = Low or High
/// (harmful), grey = no status.
ZTone soilTone(String? colour) => switch (colour) {
      'green' => ZTone.good,
      'amber' => ZTone.warn,
      'red' => ZTone.bad,
      _ => ZTone.neutral,
    };

/// The history list's "fertility status" (`overall`) as a tone.
ZTone overallTone(String? overall) => switch (overall) {
      'Optimal' => ZTone.good,
      'Medium' => ZTone.warn,
      'Low' => ZTone.bad,
      _ => ZTone.neutral,
    };

/// `overall` in the app's words when the server sent no `overall_text`.
String overallLabel(BuildContext context, String? overall, [String? text]) {
  if (text != null && text.isNotEmpty) return text;
  return switch (overall) {
    'Optimal' => context.tr('soil_overall_optimal'),
    'Medium' => context.tr('soil_overall_medium'),
    'Low' => context.tr('soil_overall_low'),
    _ => context.tr('soil_overall_unknown'),
  };
}

String fmtSoil(double v) {
  if (v == v.roundToDouble() && v.abs() < 100000) return v.toInt().toString();
  return v.abs() >= 10 ? v.toStringAsFixed(1) : v.toStringAsFixed(2);
}

/// "2026-12-04T07:47:08" -> local date as the app shows dates.
String soilDate(BuildContext context, String iso) {
  final t = DateTime.tryParse(iso.endsWith('Z') || iso.contains('+') || iso.length <= 10 ? iso : '${iso}Z')?.toLocal();
  if (t == null) return iso;
  return MaterialLocalizations.of(context).formatMediumDate(t);
}

/// The crop name the soil API uses (wheat, rice…) in the app's language.
String soilCropLabel(BuildContext context, String crop) => context.trValue(crop[0].toUpperCase() + crop.substring(1));

/// One measured value with its status chip (FR2.3).
class SoilResultTile extends StatelessWidget {
  final SoilResultRow row;
  const SoilResultTile({super.key, required this.row});

  @override
  Widget build(BuildContext context) {
    final tone = soilTone(row.colour);
    final value = row.value == null ? (row.band ?? '—') : '${fmtSoil(row.value!)}${row.unit.isEmpty ? '' : ' ${row.unit}'}';
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          Container(
            width: 6.w,
            height: 36.h,
            decoration: BoxDecoration(
              color: tone == ZTone.neutral ? ZaraiColors.rule : tone.ink,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.label, style: ZType.label),
                Text(value, textDirection: TextDirection.ltr, style: ZType.bodySm.copyWith(color: ZaraiColors.matti)),
              ],
            ),
          ),
          if (row.statusText != null) ZStatusPill(label: row.statusText!, tone: tone),
        ],
      ),
    );
  }
}

/// "Source S11 · 2600 samples · 2011-2013": shown under every estimate.
class SoilSourceLine extends StatelessWidget {
  final SoilSource source;
  final int? nTests;
  const SoilSourceLine({super.key, required this.source, this.nTests});

  @override
  Widget build(BuildContext context) {
    final n = nTests?.toString() ?? source.nSamples;
    final parts = [
      if (source.id != null) context.tr('soil_src', {'id': source.id!}),
      if (n != null) context.tr('soil_samples', {'n': n}),
      if (source.period != null) source.period!,
    ];
    if (parts.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(top: 2.h),
      child: Text(parts.join(' · '), style: ZType.caption.copyWith(fontSize: 11.sp)),
    );
  }
}

/// A short list of server texts (warnings, things to fill in) in a banner.
class SoilNotes extends StatelessWidget {
  final List<String> lines;
  final ZTone tone;
  final IconData icon;
  const SoilNotes({super.key, required this.lines, this.tone = ZTone.warn, this.icon = ZIcons.warning});

  @override
  Widget build(BuildContext context) {
    if (lines.isEmpty) return const SizedBox.shrink();
    return ZBanner(tone: tone, icon: icon, message: lines.map((l) => '• $l').join('\n'));
  }
}
