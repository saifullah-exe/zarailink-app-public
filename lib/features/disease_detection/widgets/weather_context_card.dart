// ============================================================================
// weather_context_card.dart
// "Weather & spray advice" card shown under a scan result.
//  * Shows the template text at once (works offline from saved weather).
//  * If the backend is reachable, swaps in the LLM's wording of the same facts.
//  * English / Urdu toggle (remembered).
// It never changes the diagnosis shown above it.
// ============================================================================

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_theme.dart';
import '../classifiers/wheat_disease_classifier.dart' show DiseasePrediction;
import '../context/disease_context_service.dart';
import '../context/disease_rules.dart';

class WeatherContextCard extends StatefulWidget {
  final String crop; // rules key: wheat, tomato, ..., chilli
  final DiseasePrediction prediction;

  const WeatherContextCard({super.key, required this.crop, required this.prediction});

  @override
  State<WeatherContextCard> createState() => _WeatherContextCardState();
}

class _WeatherContextCardState extends State<WeatherContextCard> {
  static const _langKey = 'disease_ctx_lang';

  DiseaseContext? _ctx;
  bool _loading = true;
  bool _llmPending = false;
  String _lang = 'ur'; // Urdu first (project rule); toggle remembered

  @override
  void initState() {
    super.initState();
    _loadLang();
    _run();
  }

  Future<void> _loadLang() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final l = prefs.getString(_langKey);
      if (l != null && mounted) setState(() => _lang = l);
    } catch (_) {}
  }

  Future<void> _setLang(String l) async {
    setState(() => _lang = l);
    try {
      (await SharedPreferences.getInstance()).setString(_langKey, l);
    } catch (_) {}
  }

  Future<void> _run({bool askPermission = false}) async {
    setState(() => _loading = true);
    DiseaseContext ctx;
    try {
      ctx = await DiseaseContextService.instance.build(
        crop: widget.crop,
        prediction: widget.prediction,
        askPermission: askPermission,
      );
    } catch (_) {
      ctx = DiseaseContext(
          state: ContextState.noData, crop: widget.crop, prediction: widget.prediction);
    }
    if (!mounted) return;
    setState(() {
      _ctx = ctx;
      _loading = false;
      _llmPending = ctx.state == ContextState.ready;
    });
    if (ctx.state != ContextState.ready) return;
    final better = await DiseaseContextService.instance.improveWithLlm(ctx);
    if (!mounted) return;
    setState(() {
      _ctx = better;
      _llmPending = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctx = _ctx;
    if (ctx != null && ctx.state == ContextState.unsupported) return const SizedBox.shrink();
    return Container(
      margin: const EdgeInsets.only(top: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.blue.shade100, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _header(),
          const SizedBox(height: 10),
          // One loading message until the final wording is ready (weather +
          // optional AI rewording), so the text does not jump when the AI
          // reply arrives. The backend call times out after 8 s and falls
          // back to the standard wording.
          if (_loading || _llmPending)
            _loadingMessage()
          else
            ..._body(ctx!),
        ],
      ),
    );
  }

  Widget _loadingMessage() {
    final ur = _lang == 'ur';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.blue.shade700),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: ur ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                Text(
                  ur ? 'آپ کے نتائج لوڈ ہو رہے ہیں...' : 'Your results are being loaded...',
                  textDirection: ur ? TextDirection.rtl : TextDirection.ltr,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.slate700),
                ),
                const SizedBox(height: 2),
                Text(
                  ur ? 'موسم دیکھا جا رہا ہے اور مشورہ تیار ہو رہا ہے' : 'Checking the weather and preparing advice',
                  textDirection: ur ? TextDirection.rtl : TextDirection.ltr,
                  style: const TextStyle(fontSize: 12, color: AppColors.slate500),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        Icon(Icons.cloud_outlined, color: Colors.blue.shade700, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            _lang == 'ur' ? 'موسم اور اسپرے کا مشورہ' : 'Weather & spray advice',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.slate700),
          ),
        ),
        _langButton('ur', 'اردو'),
        const SizedBox(width: 4),
        _langButton('en', 'EN'),
      ],
    );
  }

  Widget _langButton(String code, String text) {
    final on = _lang == code;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _setLang(code),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: on ? Colors.blue.shade700 : Colors.blue.shade50,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(text,
            style: TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, color: on ? Colors.white : Colors.blue.shade800)),
      ),
    );
  }

  List<Widget> _body(DiseaseContext ctx) {
    final ur = _lang == 'ur';
    switch (ctx.state) {
      case ContextState.noPermission:
        return [
          _note(ur
              ? 'اپنے علاقے کے موسم کے مطابق مشورے کے لیے لوکیشن کی اجازت دیں۔'
              : 'Allow location to get advice based on the weather in your area.'),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => _run(askPermission: true),
            icon: const Icon(Icons.my_location, size: 18),
            label: Text(ur ? 'لوکیشن کی اجازت دیں' : 'Allow location'),
          ),
        ];
      case ContextState.permissionDeniedForever:
        return [
          _note(ur
              ? 'لوکیشن کی اجازت بند ہے۔ موسم کا مشورہ دیکھنے کے لیے سیٹنگز میں اجازت دیں۔'
              : 'Location permission is turned off. Allow it in Settings to see weather advice.'),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () async {
              await Geolocator.openAppSettings();
            },
            child: Text(ur ? 'سیٹنگز کھولیں' : 'Open settings'),
          ),
        ];
      case ContextState.locationOff:
        return [
          _note(ur
              ? 'فون کی لوکیشن بند ہے۔ لوکیشن آن کر کے دوبارہ کوشش کریں۔'
              : "The phone's location is off. Turn it on and try again."),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => _run(askPermission: true), child: Text(ur ? 'دوبارہ کوشش' : 'Try again')),
        ];
      case ContextState.noData:
        return [
          _note(ur
              ? 'موسم کا ڈیٹا موجود نہیں۔ ایک بار انٹرنیٹ سے جڑیں تاکہ آپ کے علاقے کا موسم محفوظ ہو جائے؛ پھر یہ آف لائن بھی کام کرے گا۔'
              : 'No weather data yet. Connect to the internet once so the weather for your area is saved; after that it also works offline.'),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: () => _run(), child: Text(ur ? 'دوبارہ کوشش' : 'Try again')),
        ];
      case ContextState.unsupported:
        return const [];
      case ContextState.ready:
        break;
    }

    final t = ctx.texts[_lang] ?? ctx.templates[_lang]!;
    final dir = ur ? TextDirection.rtl : TextDirection.ltr;
    return [
      _section(Icons.thermostat, ur ? 'پچھلے ہفتے کا موسم' : "Last week's weather", t.weather, dir),
      if (t.fit != null) _fitSection(ctx.verdict, t.fit!, dir),
      if (t.risk != null)
        _section(Icons.visibility_outlined, ur ? 'نظر رکھیں' : 'Keep watch', t.risk!, dir,
            color: ctx.risks.isEmpty ? AppColors.slate700 : Colors.orange.shade900),
      if (t.spray != null) _section(Icons.water_drop_outlined, ur ? 'اسپرے' : 'Spraying', t.spray!, dir),
      const SizedBox(height: 6),
      Text(
        _footer(ctx),
        style: TextStyle(fontSize: 10.5, color: Colors.grey.shade600),
      ),
    ];
  }

  String _footer(DiseaseContext ctx) {
    final ur = _lang == 'ur';
    final src = ctx.textSource == 'llm' ? (ur ? 'الفاظ: AI' : 'wording: AI') : (ur ? 'الفاظ: معیاری' : 'wording: standard');
    return ur
        ? 'موسم: Open-Meteo · قواعد ${ctx.rulesVersion} · $src · یہ مشورہ تشخیص نہیں بدلتا۔'
        : 'Weather: Open-Meteo · rules ${ctx.rulesVersion} · $src · This advice does not change the diagnosis.';
  }

  Widget _note(String text) => Text(
        text,
        textDirection: _lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
        style: const TextStyle(fontSize: 13.5, color: AppColors.slate700, height: 1.4),
      );

  Widget _fitSection(Verdict? v, String text, TextDirection dir) {
    final ur = _lang == 'ur';
    final (IconData icon, Color color, String title) = switch (v?.fit) {
      WeatherFit.supports => (Icons.trending_up, Colors.orange.shade900, ur ? 'موسم اس بیماری کے حق میں ہے' : 'Weather favours this'),
      WeatherFit.against => (Icons.trending_down, Colors.blue.shade800, ur ? 'موسم اس بیماری کے حق میں نہیں' : 'Weather does not favour this'),
      WeatherFit.noLink => (Icons.remove, AppColors.slate700, ur ? 'موسم کا تعلق کم ہے' : 'Weather matters little'),
      _ => (Icons.remove, AppColors.slate700, ur ? 'موسم غیر جانبدار' : 'Weather is neutral'),
    };
    return _section(icon, title, text, dir, color: color);
  }

  Widget _section(IconData icon, String title, String text, TextDirection dir, {Color? color}) {
    final c = color ?? AppColors.slate700;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Directionality(
        textDirection: dir,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: c),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: c)),
                  const SizedBox(height: 2),
                  Text(text, style: const TextStyle(fontSize: 13.5, height: 1.4, color: Color(0xFF263238))),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
