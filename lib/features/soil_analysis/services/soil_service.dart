import 'dart:io';
import 'dart:ui' show Size;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../../core/services/api_service.dart';
import '../models/soil_models.dart';

/// The soil endpoints (api reference §19.2, farmer only). Every call takes
/// `lang` (ur | en | pa | skr) so the server's texts come back ready to show.
abstract class SoilApi {
  Future<AreaEstimate> areaEstimate({required String plotId, required String lang});
  Future<ParsedReport> parseReport(OcrPage page, {required String lang});
  Future<AnalysisResult> advice({
    required Map<String, dynamic> values,
    required SoilCropContext crop,
    String? plotId,
    required String lang,
  });
  Future<SoilAnalysis> save({
    required Map<String, dynamic> values,
    required SoilCropContext crop,
    required String plotId,
    required String inputType,
    String? sampleDate,
    String? labName,
    required String lang,
  });
  Future<List<SoilAnalysisSummary>> history({String? plotId, required String lang});
  Future<SoilAnalysis> analysis(String id, {required String lang});
  Future<void> delete(String id);
  Future<List<SoilLab>> labs({required String plotId, int limit = 5});
}

class HttpSoilApi implements SoilApi {
  const HttpSoilApi();

  static const _base = '/api/v1/soil';
  ApiClient get _api => ApiClient.instance;

  static String _q(String path, Map<String, String?> params) => Uri(
        path: path,
        queryParameters: {
          for (final e in params.entries)
            if (e.value != null && e.value!.isNotEmpty) e.key: e.value!,
        },
      ).toString();

  static Map<String, dynamic> _m(dynamic json) => json is Map ? Map<String, dynamic>.from(json) : <String, dynamic>{};

  @override
  Future<AreaEstimate> areaEstimate({required String plotId, required String lang}) async =>
      AreaEstimate.fromJson(_m(await _api.get(_q('$_base/area-estimate', {'plot_id': plotId, 'lang': lang}))));

  @override
  Future<ParsedReport> parseReport(OcrPage page, {required String lang}) async {
    // The body must stay under 64 KB and 400 lines.
    final lines = [
      for (final l in page.lines)
        if (l.text.trim().isNotEmpty) l,
    ].take(400).toList();
    final json = await _api.post('$_base/report/parse', {
      'lines': [for (final l in lines) l.toJson()],
      'page_width': ?page.width,
      'page_height': ?page.height,
      'lang': lang,
    });
    return ParsedReport.fromJson(_m(json));
  }

  static Map<String, dynamic> _body(
    Map<String, dynamic> values,
    SoilCropContext crop,
    String? plotId,
    String lang,
  ) =>
      {
        'values': values,
        ...crop.toJson(),
        'farm_plot_id': ?plotId,
        'lang': lang,
      };

  @override
  Future<AnalysisResult> advice({
    required Map<String, dynamic> values,
    required SoilCropContext crop,
    String? plotId,
    required String lang,
  }) async =>
      AnalysisResult.fromJson(_m(await _api.post('$_base/advice', _body(values, crop, plotId, lang))));

  @override
  Future<SoilAnalysis> save({
    required Map<String, dynamic> values,
    required SoilCropContext crop,
    required String plotId,
    required String inputType,
    String? sampleDate,
    String? labName,
    required String lang,
  }) async {
    final json = await _api.post('$_base/analyses', {
      ..._body(values, crop, plotId, lang),
      'input_type': inputType,
      if (sampleDate != null && sampleDate.isNotEmpty) 'sample_date': sampleDate,
      if (labName != null && labName.trim().isNotEmpty) 'lab_name': labName.trim(),
    });
    return SoilAnalysis.fromJson(_m(json));
  }

  @override
  Future<List<SoilAnalysisSummary>> history({String? plotId, required String lang}) async {
    final json = _m(await _api.get(_q('$_base/analyses', {'plot_id': plotId, 'limit': '50', 'lang': lang})));
    return [
      for (final j in (json['items'] as List? ?? const []))
        if (j is Map) SoilAnalysisSummary.fromJson(Map<String, dynamic>.from(j)),
    ];
  }

  @override
  Future<SoilAnalysis> analysis(String id, {required String lang}) async =>
      SoilAnalysis.fromJson(_m(await _api.get(_q('$_base/analyses/$id', {'lang': lang}))));

  @override
  Future<void> delete(String id) => _api.delete('$_base/analyses/$id');

  @override
  Future<List<SoilLab>> labs({required String plotId, int limit = 5}) async {
    final json = _m(await _api.get(_q('$_base/labs', {'plot_id': plotId, 'limit': '$limit'})));
    return [
      for (final j in (json['items'] as List? ?? const []))
        if (j is Map) SoilLab.fromJson(Map<String, dynamic>.from(j)),
    ];
  }
}

/// Reads a lab report photo on the phone with Google ML Kit text recognition
/// (Latin script, offline). Only the recognised lines are sent on; the image
/// stays on the phone. ML Kit cannot read Urdu, so Urdu-only reports come
/// back (nearly) empty and the farmer types the values instead.
abstract class SoilReportReader {
  Future<OcrPage> read(File image);
}

class MlKitReportReader implements SoilReportReader {
  const MlKitReportReader();

  @override
  Future<OcrPage> read(File image) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final text = await recognizer.processImage(InputImage.fromFile(image));
      final lines = <OcrLine>[];
      double maxX = 0, maxY = 0;
      for (final block in text.blocks) {
        for (final line in block.lines) {
          final b = line.boundingBox;
          if (b.right > maxX) maxX = b.right;
          if (b.bottom > maxY) maxY = b.bottom;
          lines.add(OcrLine(line.text, confidence: line.confidence, box: [b.left, b.top, b.right, b.bottom]));
        }
      }
      // Lines top to bottom, then left to right, like the report reads.
      lines.sort((a, b) {
        final dy = (a.box![1] - b.box![1]);
        if (dy.abs() > 8) return dy.sign.toInt();
        return (a.box![0] - b.box![0]).sign.toInt();
      });
      final size = maxX > 0 && maxY > 0 ? Size(maxX, maxY) : null;
      return OcrPage(lines, width: size?.width.ceil(), height: size?.height.ceil());
    } finally {
      await recognizer.close();
    }
  }
}
