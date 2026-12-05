import '../../marketplace/models/json_num.dart';

/// Module 2 soil analysis: the objects of api reference §19.1.
///
/// Text the farmer reads (`text`, `label`, `status_text`, …) comes from the
/// server already in the asked language; numbers and codes never change
/// with the language.

Map<String, dynamic> _map(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
List _list(dynamic v) => v is List ? v : const [];
List<String> _strings(dynamic v) => [for (final s in _list(v)) '$s'];
String? _str(dynamic v) => v == null || '$v'.isEmpty ? null : '$v';

/// One number on a lab report the farmer can type or confirm.
class LabField {
  final String key; // LabValues field name
  final String labelKey; // app_strings key
  final String unit; // shown next to the box ('' = none)
  final double? max; // top of the legal range (422 above it)
  final bool common; // shown without opening "more values"
  final bool signed; // may be negative (RSC)

  const LabField(this.key, this.labelKey, {this.unit = '', this.max, this.common = false, this.signed = false});
}

/// The report values in the order the entry form shows them.
const labFields = <LabField>[
  LabField('ph', 'soil_f_ph', max: 14, common: true),
  LabField('ec', 'soil_f_ec', common: true),
  LabField('om_pct', 'soil_f_om', unit: '%', common: true),
  LabField('p_mgkg', 'soil_f_p', unit: 'mg/kg', common: true),
  LabField('k_mgkg', 'soil_f_k', unit: 'mg/kg', common: true),
  LabField('zn_mgkg', 'soil_f_zn', unit: 'mg/kg', common: true),
  LabField('b_mgkg', 'soil_f_b', unit: 'mg/kg', common: true),
  LabField('sat_pct', 'soil_f_sat', unit: '%', common: true),
  LabField('oc_pct', 'soil_f_oc', unit: '%'),
  LabField('n_total_pct', 'soil_f_n', unit: '%'),
  LabField('fe_mgkg', 'soil_f_fe', unit: 'mg/kg'),
  LabField('mn_mgkg', 'soil_f_mn', unit: 'mg/kg'),
  LabField('cu_mgkg', 'soil_f_cu', unit: 'mg/kg'),
  LabField('sar', 'soil_f_sar'),
  LabField('esp', 'soil_f_esp', unit: '%', max: 100),
  LabField('cec', 'soil_f_cec'),
  LabField('gypsum_req_t_acre', 'soil_f_gypsum', unit: 't/acre'),
  LabField('ec_iw', 'soil_f_ec_iw', unit: 'µS/cm'),
  LabField('sar_iw', 'soil_f_sar_iw'),
  LabField('rsc', 'soil_f_rsc', signed: true),
];

LabField? labFieldOf(String key) {
  for (final f in labFields) {
    if (f.key == key) return f;
  }
  return null;
}

const ecUnits = ['dS/m', 'mS/cm', 'mmhos/cm', 'uS/cm'];
const phMethods = ['unknown', 'paste', '1:2.5', '1:1'];
const pMethods = ['unknown', 'olsen', 'ab_dtpa', 'bray'];
const kMethods = ['unknown', 'nh4oac', 'ab_dtpa'];

/// Crops the soil advice has doses for, and their varieties.
const soilCrops = ['wheat', 'rice', 'cotton', 'maize', 'sugarcane'];
const soilVarieties = <String, List<String>>{
  'rice': ['basmati', 'coarse'],
  'maize': ['hybrid'],
  'sugarcane': ['spring', 'ratoon'],
};

/// Problems in typed values, found before anything is sent (the server
/// answers the same cases with 422). Key = field, value = app_strings key.
Map<String, String> checkLabValues(Map<String, double?> values) {
  final out = <String, String>{};
  for (final e in values.entries) {
    final v = e.value;
    if (v == null) continue;
    final f = labFieldOf(e.key);
    if (v < 0 && !(f?.signed ?? false)) {
      out[e.key] = 'soil_err_negative';
    } else if (f?.max != null && v > f!.max!) {
      out[e.key] = e.key == 'ph' ? 'soil_err_ph' : 'soil_err_range';
    }
  }
  return out;
}

/// The crop part of an advice request.
class SoilCropContext {
  final String? crop;
  final String? variety;
  final bool irrigated;
  final double? rainfallMm;

  const SoilCropContext({this.crop, this.variety, this.irrigated = true, this.rainfallMm});

  Map<String, dynamic> toJson() => {
        if (crop != null) 'crop': crop,
        if (variety != null) 'variety': variety,
        'irrigated': irrigated,
        if (rainfallMm != null) 'rainfall_mm': rainfallMm,
      };
}

// ── POST /soil/report/parse ────────────────────────────────────────────────

/// One line ML Kit read on the phone. The picture itself never leaves it.
class OcrLine {
  final String text;
  final double? confidence;
  final List<double>? box; // left, top, right, bottom (px)
  const OcrLine(this.text, {this.confidence, this.box});

  Map<String, dynamic> toJson() => {
        'text': text,
        if (confidence != null) 'confidence': confidence!.clamp(0.0, 1.0),
        if (box != null) 'box': [for (final v in box!) v.round()],
      };
}

class OcrPage {
  final List<OcrLine> lines;
  final int? width, height;
  const OcrPage(this.lines, {this.width, this.height});
  bool get isEmpty => lines.every((l) => l.text.trim().isEmpty);
}

class ParsedField {
  final double? value;
  final String? unit;
  final double? confidence;
  final String? sourceText;
  const ParsedField({this.value, this.unit, this.confidence, this.sourceText});

  factory ParsedField.fromJson(Map<String, dynamic> j) => ParsedField(
        value: numOrNull(j['value']),
        unit: _str(j['unit']),
        confidence: numOrNull(j['confidence']),
        sourceText: _str(j['source_text']),
      );
}

class ParsedReport {
  final bool isSoilReport;
  final Map<String, ParsedField> fields;
  final Set<String> lowConfidence;
  final Set<String> unreadable;
  final String? labName;
  final String? sampleDate;
  final List<String> warningsText;

  const ParsedReport({
    required this.isSoilReport,
    required this.fields,
    this.lowConfidence = const {},
    this.unreadable = const {},
    this.labName,
    this.sampleDate,
    this.warningsText = const [],
  });

  factory ParsedReport.fromJson(Map<String, dynamic> j) {
    final meta = _map(j['meta']);
    final texts = _strings(j['warnings_text']);
    return ParsedReport(
      isSoilReport: j['is_soil_report'] == true,
      fields: {for (final e in _map(j['fields']).entries) e.key: ParsedField.fromJson(_map(e.value))},
      lowConfidence: _strings(j['low_confidence']).toSet(),
      unreadable: _strings(j['unreadable']).toSet(),
      labName: _str(meta['lab_name']),
      sampleDate: _str(meta['sample_date']),
      warningsText: texts.isNotEmpty ? texts : _strings(j['warnings']),
    );
  }

  /// Numbers that were read (not the unreadable ones).
  int get readCount => fields.values.where((f) => f.value != null).length;
}

// ── AnalysisResult ─────────────────────────────────────────────────────────

class SoilResultRow {
  final String name;
  final double? value;
  final String unit;
  final String? status; // Low | Medium | Optimal | High | null
  final String colour; // green | amber | red | grey
  final String label;
  final String? statusText;
  final String? band;
  final String? methodNotes;

  const SoilResultRow({
    required this.name,
    this.value,
    this.unit = '',
    this.status,
    this.colour = 'grey',
    required this.label,
    this.statusText,
    this.band,
    this.methodNotes,
  });

  factory SoilResultRow.fromJson(Map<String, dynamic> j) => SoilResultRow(
        name: '${j['name'] ?? ''}',
        value: numOrNull(j['value']),
        unit: '${j['unit'] ?? ''}',
        status: _str(j['status']),
        colour: '${j['colour'] ?? j['color'] ?? 'grey'}',
        label: '${j['label'] ?? j['name'] ?? ''}',
        statusText: _str(j['status_text']) ?? _str(j['status']),
        band: _str(j['band']),
        methodNotes: _str(j['method_notes']),
      );
}

class SoilProduct {
  final String name;
  final double? bagsPerAcre;
  final double? kgPerAcre;
  final String? timing;
  const SoilProduct({required this.name, this.bagsPerAcre, this.kgPerAcre, this.timing});

  factory SoilProduct.fromJson(Map<String, dynamic> j) => SoilProduct(
        name: '${j['name'] ?? ''}',
        bagsPerAcre: numOrNull(j['bags_per_acre']),
        kgPerAcre: numOrNull(j['kg_per_acre']),
        timing: _str(j['timing']),
      );
}

class SoilAdvice {
  final String layer; // soil | crop
  final String text;
  final String? textEn;
  final List<SoilProduct> products;

  const SoilAdvice({required this.layer, required this.text, this.textEn, this.products = const []});

  factory SoilAdvice.fromJson(Map<String, dynamic> j) => SoilAdvice(
        layer: '${j['layer'] ?? 'crop'}',
        text: '${j['text'] ?? j['text_en'] ?? ''}',
        textEn: _str(j['text_en']),
        products: [for (final p in _list(j['products'])) SoilProduct.fromJson(_map(p))],
      );
}

class AnalysisResult {
  final List<SoilResultRow> results;
  final List<SoilAdvice> advice;
  final List<String> warningsText;
  final List<String> needsInput; // codes
  final List<String> needsInputText;
  final String? overall; // Low | Medium | Optimal
  final String? overallText;

  const AnalysisResult({
    this.results = const [],
    this.advice = const [],
    this.warningsText = const [],
    this.needsInput = const [],
    this.needsInputText = const [],
    this.overall,
    this.overallText,
  });

  factory AnalysisResult.fromJson(Map<String, dynamic> j) {
    final texts = _strings(j['warnings_text']);
    return AnalysisResult(
      results: [for (final r in _list(j['results'])) SoilResultRow.fromJson(_map(r))],
      advice: [for (final a in _list(j['advice'])) SoilAdvice.fromJson(_map(a))],
      warningsText: texts.isNotEmpty ? texts : _strings(j['warnings']),
      needsInput: _strings(j['needs_input']),
      needsInputText: _strings(j['needs_input_text']),
      overall: _str(j['overall']),
      overallText: _str(j['overall_text']),
    );
  }

  /// FR2.4: no crop chosen, so there is no fertiliser plan yet.
  bool get needsCrop => needsInput.contains('crop');

  /// The server set these values aside until the farmer confirms them.
  List<String> get toConfirm => [
        for (final c in needsInput)
          if (c.startsWith('confirm ')) c.substring(8).trim(),
      ];
}

/// A saved analysis (POST /soil/analyses, GET /soil/analyses/{id}).
class SoilAnalysis {
  final String id;
  final String? farmPlotId;
  final String? plotName;
  final String inputType; // scan | manual
  final String? crop;
  final String? variety;
  final String? sampleDate;
  final String? labName;
  final Map<String, dynamic> values;
  final AnalysisResult result;
  final String createdAt;

  const SoilAnalysis({
    required this.id,
    this.farmPlotId,
    this.plotName,
    this.inputType = 'manual',
    this.crop,
    this.variety,
    this.sampleDate,
    this.labName,
    this.values = const {},
    required this.result,
    this.createdAt = '',
  });

  factory SoilAnalysis.fromJson(Map<String, dynamic> j) => SoilAnalysis(
        id: '${j['id'] ?? ''}',
        farmPlotId: _str(j['farm_plot_id']),
        plotName: _str(j['plot_name']),
        inputType: '${j['input_type'] ?? 'manual'}',
        crop: _str(j['crop']),
        variety: _str(j['variety']),
        sampleDate: _str(j['sample_date']),
        labName: _str(j['lab_name']),
        values: _map(j['values']),
        result: AnalysisResult.fromJson(_map(j['result'])),
        createdAt: '${j['created_at'] ?? ''}',
      );
}

/// One summary figure of a history row.
class SoilSummaryValue {
  final double? value;
  final String? status;
  final String colour;
  const SoilSummaryValue({this.value, this.status, this.colour = 'grey'});

  factory SoilSummaryValue.fromJson(dynamic v) {
    if (v is Map) {
      final j = Map<String, dynamic>.from(v);
      return SoilSummaryValue(value: numOrNull(j['value']), status: _str(j['status']), colour: '${j['colour'] ?? 'grey'}');
    }
    return SoilSummaryValue(value: numOrNull(v));
  }
}

/// A row of the history list (GET /soil/analyses).
class SoilAnalysisSummary {
  final String id;
  final String? plotName;
  final String createdAt;
  final String? sampleDate;
  final String inputType;
  final String? crop;
  final String? overall;
  final String? overallText;
  final Map<String, SoilSummaryValue> summary; // om_pct, p_mgkg, k_mgkg, ph, ece

  const SoilAnalysisSummary({
    required this.id,
    this.plotName,
    this.createdAt = '',
    this.sampleDate,
    this.inputType = 'manual',
    this.crop,
    this.overall,
    this.overallText,
    this.summary = const {},
  });

  factory SoilAnalysisSummary.fromJson(Map<String, dynamic> j) => SoilAnalysisSummary(
        id: '${j['id'] ?? ''}',
        plotName: _str(j['plot_name']),
        createdAt: '${j['created_at'] ?? ''}',
        sampleDate: _str(j['sample_date']),
        inputType: '${j['input_type'] ?? 'manual'}',
        crop: _str(j['crop']),
        overall: _str(j['overall']),
        overallText: _str(j['overall_text']),
        summary: {for (final e in _map(j['summary']).entries) e.key: SoilSummaryValue.fromJson(e.value)},
      );
}

// ── GET /soil/area-estimate (FR2.8) ────────────────────────────────────────

/// Where a figure comes from: shown next to every value (UI rule).
class SoilSource {
  final String? id;
  final String? nSamples;
  final String? period;
  const SoilSource({this.id, this.nSamples, this.period});

  factory SoilSource.fromJson(dynamic v) {
    final j = _map(v);
    return SoilSource(id: _str(j['id']), nSamples: _str(j['n_samples']), period: _str(j['period']));
  }

  bool get isEmpty => id == null && nSamples == null && period == null;
}

/// "Average of N tests" figure (pH, salinity, OM).
class DistrictAverage {
  final double? value;
  final String unit;
  final int? nTests;
  final String? method;
  final String? classText;
  final SoilSource source;

  const DistrictAverage({this.value, this.unit = '', this.nTests, this.method, this.classText, this.source = const SoilSource()});

  static DistrictAverage? fromJson(dynamic v) {
    if (v is! Map) return null;
    final j = Map<String, dynamic>.from(v);
    return DistrictAverage(
      value: numOrNull(j['value']),
      unit: '${j['unit'] ?? ''}',
      nTests: numOrNull(j['n_tests'])?.toInt(),
      method: _str(j['method']),
      classText: _str(j['class_text']) ?? _str(j['ffc_class']) ?? _str(j['class']),
      source: SoilSource.fromJson(j['source']),
    );
  }
}

class NutrientShare {
  final String key; // om | p | k
  final double? pctLow;
  final String? basis;
  final String? classRule;
  final SoilSource source;
  final DistrictAverage? average;

  const NutrientShare({required this.key, this.pctLow, this.basis, this.classRule, this.source = const SoilSource(), this.average});

  factory NutrientShare.fromJson(String key, Map<String, dynamic> j) => NutrientShare(
        key: key,
        pctLow: numOrNull(j['pct_low']),
        basis: _str(j['basis']),
        classRule: _str(j['class_rule']),
        source: SoilSource.fromJson(j['source']),
        average: DistrictAverage.fromJson(j['district_average']),
      );
}

class AreaEstimate {
  final bool available;
  final String? reason;
  final String? message;
  final String? district;
  final String? tehsil;
  final String? disclaimer;
  final String? parentText; // districts made 2022-25: facts from the parent

  final String? soilTypeText;
  final String? soilTypeConfidence;
  final String? soilTypeBasis;
  final SoilSource soilTypeSource;

  final double? phMean;
  final double? phPctAbove85;
  final String? phBasis;
  final SoilSource phSource;
  final DistrictAverage? phAverage;

  final String sodicLevel; // high | medium | low | unknown
  final String? sodicText;
  final double? sodicPct;
  final SoilSource sodicSource;

  final DistrictAverage? salinity;
  final List<NutrientShare> nutrients;
  final String? microText;
  final double? rainfallMm;
  final String? rainfallSource;
  final String? cottonZone;
  final String? basisNote; // punjab_wide: "n districts"

  const AreaEstimate({
    required this.available,
    this.reason,
    this.message,
    this.district,
    this.tehsil,
    this.disclaimer,
    this.parentText,
    this.soilTypeText,
    this.soilTypeConfidence,
    this.soilTypeBasis,
    this.soilTypeSource = const SoilSource(),
    this.phMean,
    this.phPctAbove85,
    this.phBasis,
    this.phSource = const SoilSource(),
    this.phAverage,
    this.sodicLevel = 'unknown',
    this.sodicText,
    this.sodicPct,
    this.sodicSource = const SoilSource(),
    this.salinity,
    this.nutrients = const [],
    this.microText,
    this.rainfallMm,
    this.rainfallSource,
    this.cottonZone,
    this.basisNote,
  });

  factory AreaEstimate.fromJson(Map<String, dynamic> j) {
    if (j['available'] == false) {
      return AreaEstimate(available: false, reason: _str(j['reason']), message: _str(j['message']));
    }
    final soil = _map(j['soil_type']);
    final ph = _map(j['ph']);
    final sodic = _map(j['sodic_risk']);
    final micro = _map(j['micronutrients']);
    final rain = _map(j['rainfall']);
    final shares = _map(j['nutrients_low_share']);
    final nDistricts = j['n_districts'] ?? ph['n_districts'] ?? soil['n_districts'];
    return AreaEstimate(
      available: true,
      district: _str(j['district']),
      tehsil: _str(j['tehsil']),
      disclaimer: _str(j['disclaimer']),
      parentText: _str(j['parent_text']),
      soilTypeText: _str(soil['text']) ?? _str(soil['class']),
      soilTypeConfidence: _str(soil['confidence']),
      soilTypeBasis: _str(soil['basis']),
      soilTypeSource: SoilSource.fromJson(soil['source']),
      phMean: numOrNull(ph['mean']),
      phPctAbove85: numOrNull(ph['pct_above_8_5']),
      phBasis: _str(ph['basis']),
      phSource: SoilSource.fromJson(ph['source']),
      phAverage: DistrictAverage.fromJson(ph['district_average']),
      sodicLevel: '${sodic['level'] ?? 'unknown'}',
      sodicText: _str(sodic['text']),
      sodicPct: numOrNull(sodic['pct']),
      sodicSource: SoilSource.fromJson(sodic['source']),
      salinity: DistrictAverage.fromJson(j['salinity_average']),
      nutrients: [
        for (final k in const ['om', 'p', 'k'])
          if (shares[k] is Map) NutrientShare.fromJson(k, _map(shares[k])),
      ],
      microText: _str(micro['text']),
      rainfallMm: numOrNull(rain['annual_mm']),
      rainfallSource: _str(_map(rain['source'])['id']),
      cottonZone: _str(j['cotton_zone']),
      basisNote: nDistricts == null ? null : '$nDistricts',
    );
  }
}

// ── GET /soil/labs ─────────────────────────────────────────────────────────

class SoilLab {
  final String name;
  final String kind; // divisional | district | reference | private
  final String? district;
  final String? address;
  final String? phone;
  final double? distanceKm;

  const SoilLab({required this.name, this.kind = 'district', this.district, this.address, this.phone, this.distanceKm});

  factory SoilLab.fromJson(Map<String, dynamic> j) => SoilLab(
        name: '${j['name'] ?? ''}',
        kind: '${j['kind'] ?? 'district'}',
        district: _str(j['district']),
        address: _str(j['address']),
        phone: _str(j['phone']),
        distanceKm: numOrNull(j['distance_km']),
      );
}
