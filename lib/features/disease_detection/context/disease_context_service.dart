// ============================================================================
// disease_context_service.dart
// Weather context for a scan result ("multi-contextual" disease detection).
//
//   diagnosis (on-device model, unchanged)
//     + saved weather (weather_cache.dart; refreshed when online)
//     -> features (weather_features.dart) -> rules (disease_rules.dart)
//     -> template text in English + Urdu (context_texts.dart)   [works offline]
//     -> optional: backend LLM rewrites the same facts            [online only]
//        POST /api/v1/disease/context-text  (spec: disease_context_layer.md)
//
// The diagnosis is never changed here. "Not sure" gets no verdict.
// ============================================================================

import 'dart:async';

import '../../../core/services/api_service.dart';
import '../classifiers/wheat_disease_classifier.dart' show DiseasePrediction;
import 'context_texts.dart';
import 'disease_rules.dart';
import 'weather_cache.dart';
import 'weather_data.dart';
import 'weather_features.dart';

const String kContextTextPath = '/api/v1/disease/context-text';
const Duration kLlmTimeout = Duration(seconds: 8);

enum ContextState { ready, noPermission, permissionDeniedForever, locationOff, noData, unsupported }

class DiseaseContext {
  final ContextState state;
  final String crop;
  final DiseasePrediction prediction;
  final WeatherFeatures? features;
  final Verdict? verdict;
  final List<Verdict> otherVerdicts;
  final List<RuleEntry> risks;
  final SprayAdvice? spray;
  final bool unsure, healthy;
  final double ageHours;
  final Map<String, ContextTexts> texts; // 'en', 'ur'
  final Map<String, ContextTexts> templates; // always the template version
  final String textSource; // 'template' | 'llm'
  final String rulesVersion;

  const DiseaseContext({
    required this.state,
    required this.crop,
    required this.prediction,
    this.features,
    this.verdict,
    this.otherVerdicts = const [],
    this.risks = const [],
    this.spray,
    this.unsure = false,
    this.healthy = false,
    this.ageHours = 0,
    this.texts = const {},
    this.templates = const {},
    this.textSource = 'template',
    this.rulesVersion = '',
  });

  DiseaseContext withTexts(Map<String, ContextTexts> t, String source) => DiseaseContext(
        state: state,
        crop: crop,
        prediction: prediction,
        features: features,
        verdict: verdict,
        otherVerdicts: otherVerdicts,
        risks: risks,
        spray: spray,
        unsure: unsure,
        healthy: healthy,
        ageHours: ageHours,
        texts: t,
        templates: templates,
        textSource: source,
        rulesVersion: rulesVersion,
      );
}

class DiseaseContextService {
  DiseaseContextService._();
  static final DiseaseContextService instance = DiseaseContextService._();

  /// Builds the context from saved weather (downloading fresh weather first
  /// if possible). [askPermission] = the farmer tapped "Allow location".
  Future<DiseaseContext> build({
    required String crop,
    required DiseasePrediction prediction,
    bool askPermission = false,
  }) async {
    final rules = await DiseaseRules.load();
    if (rules.crops[crop] == null) {
      return DiseaseContext(state: ContextState.unsupported, crop: crop, prediction: prediction);
    }

    WeatherData? data = await WeatherCache.instance.load();
    WeatherFetchStatus? status;
    if (data == null || data.ageHours() >= kFreshHours || askPermission) {
      final r = await WeatherCache.instance
          .refresh(askPermission: askPermission)
          .timeout(const Duration(seconds: 20),
              onTimeout: () => const WeatherFetchResult(WeatherFetchStatus.networkError));
      status = r.status;
      data = r.data ?? data;
    }
    if (data == null || data.ageHours() > kMaxUsableHours) {
      final state = switch (status) {
        WeatherFetchStatus.noPermission => ContextState.noPermission,
        WeatherFetchStatus.permissionDeniedForever => ContextState.permissionDeniedForever,
        WeatherFetchStatus.locationOff => ContextState.locationOff,
        _ => ContextState.noData,
      };
      return DiseaseContext(state: state, crop: crop, prediction: prediction);
    }

    final f = WeatherFeatures.compute(data);
    if (!f.usable) {
      return DiseaseContext(state: ContextState.noData, crop: crop, prediction: prediction);
    }
    return _fromFeatures(rules, crop, prediction, f, data.ageHours());
  }

  /// Pure part (no I/O): used by build() and by the tests.
  DiseaseContext fromFeatures(DiseaseRules rules, String crop, DiseasePrediction p,
          WeatherFeatures f, {double ageHours = 0}) =>
      _fromFeatures(rules, crop, p, f, ageHours);

  DiseaseContext _fromFeatures(
      DiseaseRules rules, String crop, DiseasePrediction p, WeatherFeatures f, double age) {
    final key = p.labelKey;
    final entry = key == null ? null : rules.entry(crop, key);
    final healthy = entry?.isHealthy ??
        p.label.toLowerCase().contains('healthy');
    final unsure = p.isUnsure || key == null;

    final verdict = (!unsure && !healthy) ? rules.verdict(crop, key, f) : null;
    final others = <Verdict>[
      for (final e in p.rawTop.skip(1)) ?rules.verdict(crop, e.key, f),
    ];
    final risks = (unsure || healthy) ? rules.riskWatch(crop, f) : const <RuleEntry>[];
    final spray = (!unsure && !healthy) ? rules.sprayAdvice(f) : null;

    ContextTexts build(String lang) {
      final note = ageNote(age, lang);
      final w = weatherSummary(f, lang);
      return ContextTexts(
        weather: note.isEmpty ? w : '$w $note',
        fit: fitText(verdict, lang),
        risk: (unsure || healthy) ? riskText(risks, unsure: unsure, lang: lang) : null,
        spray: spray == null ? null : sprayText(spray, rules.spray, f.nowWall, lang),
      );
    }

    final templates = {'en': build('en'), 'ur': build('ur')};
    return DiseaseContext(
      state: ContextState.ready,
      crop: crop,
      prediction: p,
      features: f,
      verdict: verdict,
      otherVerdicts: others,
      risks: risks,
      spray: spray,
      unsure: unsure,
      healthy: healthy,
      ageHours: age,
      texts: templates,
      templates: templates,
      rulesVersion: rules.version,
    );
  }

  /// Request body for the backend (see disease_context_layer.md).
  Map<String, dynamic> requestBody(DiseaseContext c, DiseaseRules rules) {
    final allowed = <String>{
      if (c.verdict != null) c.verdict!.entry.key,
      for (final r in c.risks) r.key,
    };
    final forbidden = [
      for (final e in (rules.crops[c.crop] ?? const <String, RuleEntry>{}).values)
        if (!e.isHealthy && !allowed.contains(e.key)) e,
    ];
    final s = c.spray;
    return {
      'crop': c.crop,
      'label_key': c.prediction.labelKey,
      'display_label': c.prediction.label,
      'confidence': double.parse(c.prediction.confidence.toStringAsFixed(3)),
      'top3': [
        for (final e in c.prediction.rawTop)
          {'label_key': e.key, 'p': double.parse(e.value.toStringAsFixed(3))}
      ],
      'is_unsure': c.unsure,
      'is_healthy': c.healthy,
      'diagnosis_name': c.verdict == null
          ? null
          : {'en': c.verdict!.entry.nameEn, 'ur': c.verdict!.entry.nameUr},
      'verdict': c.verdict == null
          ? null
          : {
              'fit': fitCode(c.verdict!.fit),
              'why': {'en': c.verdict!.why('en'), 'ur': c.verdict!.why('ur')},
            },
      'other_verdicts': [
        for (final v in c.otherVerdicts) {'label_key': v.entry.key, 'fit': fitCode(v.fit)}
      ],
      'risk_watch': [
        for (final r in c.risks) {'label_key': r.key, 'name': {'en': r.nameEn, 'ur': r.nameUr}}
      ],
      'spray': s == null
          ? null
          : {
              'status': switch (s.status) {
                SprayStatus.now => 'now',
                SprayStatus.later => 'later',
                SprayStatus.noWindow => 'no_window',
                SprayStatus.unknown => 'unknown',
              },
              'best_hour': s.bestHour?.toIso8601String().substring(0, 16),
              'blocker': s.blocker,
              'hours_to_rain': s.hoursToRain?.round(),
            },
      'weather': c.features?.summary(),
      'weather_age_hours': double.parse(c.ageHours.toStringAsFixed(1)),
      'templates': {for (final e in c.templates.entries) e.key: e.value.toJson()},
      'forbidden_names': {
        'en': [for (final e in forbidden) e.nameEn],
        'ur': [for (final e in forbidden) e.nameUr],
      },
      'rules_version': c.rulesVersion,
    };
  }

  /// Online only: asks the backend LLM to rewrite the template texts. Returns
  /// [c] unchanged if offline, slow, or the reply is not usable.
  Future<DiseaseContext> improveWithLlm(DiseaseContext c) async {
    if (c.state != ContextState.ready) return c;
    try {
      final rules = await DiseaseRules.load();
      final body = requestBody(c, rules);
      final reply = await ApiClient.instance.post(kContextTextPath, body).timeout(kLlmTimeout);
      if (reply is! Map<String, dynamic>) return c;
      // Backend answers 200 with its own templates when Groq was not used.
      if (reply['source'] != 'llm') return c;
      final forbidden = (body['forbidden_names'] as Map<String, dynamic>);
      final out = <String, ContextTexts>{};
      for (final lang in ['en', 'ur']) {
        final t = ContextTexts.fromJson(
            reply[lang] as Map<String, dynamic>?, c.templates[lang]!);
        out[lang] = namesOtherDisease(t, (forbidden[lang] as List).cast<String>())
            ? c.templates[lang]!
            : t;
      }
      return c.withTexts(out, 'llm');
    } catch (_) {
      return c; // offline / backend down / timeout: keep the templates
    }
  }

  /// Second guard (the backend checks too): reject a reply that names a
  /// disease the model did not give.
  static bool namesOtherDisease(ContextTexts t, List<String> forbidden) {
    final all = [t.weather, t.fit, t.risk, t.spray].whereType<String>().join(' ').toLowerCase();
    return forbidden.any((n) => n.isNotEmpty && all.contains(n.toLowerCase()));
  }
}
