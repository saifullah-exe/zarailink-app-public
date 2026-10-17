
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:geolocator/geolocator.dart';

import '../../../shared/widgets/widgets.dart';
import '../classifiers/wheat_disease_classifier.dart' show DiseasePrediction;
import '../context/disease_context_service.dart';
import '../context/disease_rules.dart';
import '../providers/weather_advice_provider.dart';

class WeatherContextCard extends ConsumerWidget {
  final String crop; // rules key: wheat, tomato, ..., chilli
  final DiseasePrediction prediction;

  const WeatherContextCard({super.key, required this.crop, required this.prediction});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = AdviceKey(crop, prediction);
    final advice = ref.watch(weatherAdviceProvider(key));
    final lang = ref.watch(adviceLangProvider);
    final ur = lang == 'ur';
    final ctx = advice.valueOrNull?.ctx;
    if (ctx != null && ctx.state == ContextState.unsupported) return const SizedBox.shrink();
    final busy = advice.isLoading || (advice.valueOrNull?.llmPending ?? false);

    return Padding(
      padding: EdgeInsets.only(top: 14.h),
      child: ZPanel(
        padding: EdgeInsets.all(16.w),
        child: Directionality(
          textDirection: ur ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(ZIcons.cloudRain, color: ZaraiColors.rain, size: 20.sp),
                  Gap(8.w),
                  Expanded(
                    child: Text(ur ? 'موسم اور اسپرے کا مشورہ' : 'Weather & spray advice', style: ZType.h3),
                  ),
                  _LangToggle(lang: lang, onSet: ref.read(adviceLangProvider.notifier).set),
                ],
              ),
              Gap(10.h),
              // One loading line until the final wording is ready (weather +
              // optional AI rewording), so the text does not jump.
              if (busy || ctx == null)
                _Loading(ur: ur)
              else
                ..._body(context, ref, key, ctx, lang),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context, WidgetRef ref, AdviceKey key, DiseaseContext ctx, String lang) {
    final ur = lang == 'ur';
    final notifier = ref.read(weatherAdviceProvider(key).notifier);
    Widget note(String text) => Text(text, style: ZType.bodySm);
    Widget action(String label, VoidCallback onTap, {IconData? icon}) => Padding(
          padding: EdgeInsets.only(top: 10.h),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: ZButton.secondary(label: label, icon: icon, expand: false, height: 44.h, onPressed: onTap),
          ),
        );

    switch (ctx.state) {
      case ContextState.noPermission:
        return [
          note(ur
              ? 'اپنے علاقے کے موسم کے مطابق مشورے کے لیے لوکیشن کی اجازت دیں۔'
              : 'Allow location to get advice based on the weather in your area.'),
          action(ur ? 'لوکیشن کی اجازت دیں' : 'Allow location', () => notifier.retry(askPermission: true),
              icon: ZIcons.location),
        ];
      case ContextState.permissionDeniedForever:
        return [
          note(ur
              ? 'لوکیشن کی اجازت بند ہے۔ موسم کا مشورہ دیکھنے کے لیے سیٹنگز میں اجازت دیں۔'
              : 'Location permission is turned off. Allow it in Settings to see weather advice.'),
          action(ur ? 'سیٹنگز کھولیں' : 'Open settings', Geolocator.openAppSettings),
        ];
      case ContextState.locationOff:
        return [
          note(ur
              ? 'فون کی لوکیشن بند ہے۔ لوکیشن آن کر کے دوبارہ کوشش کریں۔'
              : "The phone's location is off. Turn it on and try again."),
          action(ur ? 'دوبارہ کوشش' : 'Try again', () => notifier.retry(askPermission: true)),
        ];
      case ContextState.noData:
        return [
          note(ur
              ? 'موسم کا ڈیٹا موجود نہیں۔ ایک بار انٹرنیٹ سے جڑیں تاکہ آپ کے علاقے کا موسم محفوظ ہو جائے؛ پھر یہ آف لائن بھی کام کرے گا۔'
              : 'No weather data yet. Connect to the internet once so the weather for your area is saved; after that it also works offline.'),
          action(ur ? 'دوبارہ کوشش' : 'Try again', notifier.retry),
        ];
      case ContextState.unsupported:
        return const [];
      case ContextState.ready:
        break;
    }

    final t = ctx.texts[lang] ?? ctx.templates[lang]!;
    return [
      _Section(icon: ZIcons.temperature, title: ur ? 'پچھلے ہفتے کا موسم' : "Last week's weather", text: t.weather),
      if (t.fit != null) _fitSection(ctx.verdict, t.fit!, ur),
      if (t.risk != null)
        _Section(
          icon: ZIcons.eye,
          title: ur ? 'نظر رکھیں' : 'Keep watch',
          text: t.risk!,
          color: ctx.risks.isEmpty ? ZaraiColors.ink : ZTone.warn.ink,
        ),
      if (t.spray != null) _Section(icon: ZIcons.spray, title: ur ? 'اسپرے' : 'Spraying', text: t.spray!),
      Gap(4.h),
      Text(_footer(ctx, ur), style: ZType.caption.copyWith(fontSize: 11.sp)),
    ];
  }

  String _footer(DiseaseContext ctx, bool ur) {
    final src = ctx.textSource == 'llm' ? (ur ? 'الفاظ: AI' : 'wording: AI') : (ur ? 'الفاظ: معیاری' : 'wording: standard');
    return ur
        ? 'موسم: Open-Meteo · قواعد ${ctx.rulesVersion} · $src · یہ مشورہ تشخیص نہیں بدلتا۔'
        : 'Weather: Open-Meteo · rules ${ctx.rulesVersion} · $src · This advice does not change the diagnosis.';
  }

  Widget _fitSection(Verdict? v, String text, bool ur) {
    final (IconData icon, Color color, String title) = switch (v?.fit) {
      WeatherFit.supports => (ZIcons.trendUp, ZTone.warn.ink, ur ? 'موسم اس بیماری کے حق میں ہے' : 'Weather favours this'),
      WeatherFit.against =>
        (ZIcons.trendDown, ZTone.info.ink, ur ? 'موسم اس بیماری کے حق میں نہیں' : 'Weather does not favour this'),
      WeatherFit.noLink => (ZIcons.info, ZaraiColors.ink, ur ? 'موسم کا تعلق کم ہے' : 'Weather matters little'),
      _ => (ZIcons.info, ZaraiColors.ink, ur ? 'موسم غیر جانبدار' : 'Weather is neutral'),
    };
    return _Section(icon: icon, title: title, text: text, color: color);
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final Color color;
  const _Section({required this.icon, required this.title, required this.text, this.color = ZaraiColors.ink});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: 4.h),
            child: Icon(icon, size: 18.sp, color: color),
          ),
          Gap(10.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ZType.label.copyWith(color: color)),
                Text(text, style: ZType.bodySm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  final bool ur;
  const _Loading({required this.ur});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8.h),
      child: Row(
        children: [
          SizedBox.square(
            dimension: 18.w,
            child: const CircularProgressIndicator(strokeWidth: 2.2, color: ZaraiColors.rain),
          ),
          Gap(12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ur ? 'آپ کے نتائج لوڈ ہو رہے ہیں...' : 'Your results are being loaded...', style: ZType.label),
                Text(
                  ur ? 'موسم دیکھا جا رہا ہے اور مشورہ تیار ہو رہا ہے' : 'Checking the weather and preparing advice',
                  style: ZType.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// اردو | EN segmented switch for the card's own language.
class _LangToggle extends StatelessWidget {
  final String lang;
  final ValueChanged<String> onSet;
  const _LangToggle({required this.lang, required this.onSet});

  @override
  Widget build(BuildContext context) {
    Widget seg(String code, String text) {
      final on = lang == code;
      return Material(
        color: on ? ZaraiColors.nehar : Colors.transparent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => onSet(code),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 2.h),
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.sp,
                height: 1.6,
                fontWeight: FontWeight.w700,
                color: on ? Colors.white : ZaraiColors.nehar,
              ),
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: ZaraiColors.neharSoft,
          borderRadius: BorderRadius.circular(ZaraiRadius.chip),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [seg('ur', 'اردو'), seg('en', 'EN')]),
      ),
    );
  }
}
