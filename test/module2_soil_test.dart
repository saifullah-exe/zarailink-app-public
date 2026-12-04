import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/soil_analysis/models/soil_models.dart';
import 'package:zarailink_app/features/soil_analysis/providers/soil_providers.dart';

/// Module 2 soil analysis: the wire objects of api reference §19.1–19.2.
void main() {
  group('report parse (FR2.1-2.2)', () {
    final json = {
      'is_soil_report': true,
      'fields': {
        'ph': {'value': 8.2, 'unit': '', 'confidence': 0.95, 'source_text': 'pH 8.2'},
        'ec': {'value': 1.4, 'unit': 'dS/m', 'confidence': 0.7, 'source_text': 'EC 1.4'},
        'p_mgkg': {'value': null, 'unit': 'mg/kg', 'confidence': 0.4, 'source_text': 'P ?'},
        'om_pct': {'value': '0.62', 'confidence': 0.9},
      },
      'low_confidence': ['ec'],
      'unreadable': ['p_mgkg'],
      'meta': {'lab_name': 'SFRI Bahawalpur', 'sample_date': '2026-10-02'},
      'warnings': ['x'],
      'warnings_text': ['ایک انتباہ'],
    };

    test('reads fields, low-confidence and unreadable lists, meta', () {
      final r = ParsedReport.fromJson(json);
      expect(r.isSoilReport, isTrue);
      expect(r.fields['ph']!.value, 8.2);
      expect(r.fields['om_pct']!.value, 0.62, reason: 'Decimal as string');
      expect(r.lowConfidence, {'ec'});
      expect(r.unreadable, {'p_mgkg'});
      expect(r.labName, 'SFRI Bahawalpur');
      expect(r.warningsText, ['ایک انتباہ'], reason: 'text in the asked language wins');
      expect(r.readCount, 3);
      expect(scanUnreadable(r), isFalse);
    });

    test('confirm screen: unreadable values are never guessed', () {
      final p = ScanPrefill.fromReport(ParsedReport.fromJson(json));
      expect(p.values.keys, containsAll(['ph', 'ec', 'om_pct']));
      expect(p.values.containsKey('p_mgkg'), isFalse);
      expect(p.ecUnit, 'dS/m');
      expect(p.lowConfidence, {'ec'});
      expect(p.sampleDate, '2026-10-02');
    });

    test('not a soil report, or nothing read, counts as unreadable', () {
      expect(scanUnreadable(ParsedReport.fromJson({'is_soil_report': false, 'fields': {}})), isTrue);
      expect(
        scanUnreadable(ParsedReport.fromJson({
          'is_soil_report': true,
          'fields': {'ph': {'value': null}},
          'unreadable': ['ph'],
        })),
        isTrue,
      );
      expect(kMaxUnreadableScans, 3);
    });

    test('OCR lines are sent with clamped confidence and integer boxes', () {
      final l = const OcrLine('pH 8.2', confidence: 1.3, box: [1.4, 2.6, 30.2, 12.5]).toJson();
      expect(l, {'text': 'pH 8.2', 'confidence': 1.0, 'box': [1, 3, 30, 13]});
      expect(const OcrLine('x').toJson(), {'text': 'x'});
    });
  });

  group('manual entry checks (FR2.5)', () {
    test('pH outside 0-14 and negatives are refused; RSC may be negative', () {
      expect(checkLabValues({'ph': 15}), {'ph': 'soil_err_ph'});
      expect(checkLabValues({'p_mgkg': -1}), {'p_mgkg': 'soil_err_negative'});
      expect(checkLabValues({'esp': 120}), {'esp': 'soil_err_range'});
      expect(checkLabValues({'rsc': -2.5, 'ph': 8.1, 'k_mgkg': null}), isEmpty);
    });

    test('crop context only sends what is set', () {
      expect(const SoilCropContext().toJson(), {'irrigated': true});
      expect(
        const SoilCropContext(crop: 'wheat', irrigated: false, rainfallMm: 350).toJson(),
        {'crop': 'wheat', 'irrigated': false, 'rainfall_mm': 350.0},
      );
      expect(soilVarieties['rice'], ['basmati', 'coarse']);
    });
  });

  group('analysis result (FR2.3-2.4)', () {
    final json = {
      'results': [
        {
          'name': 'p_mgkg', 'value': 5.5, 'unit': '', 'status': 'Low', 'colour': 'red',
          'label': 'فاسفورس', 'status_text': 'کم', 'band': null, 'confidence': 0.9,
          'rule_ids': ['K1.T7.p_mgkg.poor'], 'method_notes': 'SFRI Table 7 p.6, method olsen',
        },
      ],
      'advice': [
        {
          'layer': 'crop',
          'text': 'گندم: ہدف 64-46-25 کلو فی ایکڑ',
          'text_en': 'Wheat target 64-46-25 kg/acre',
          'products': [
            {'name': 'DAP', 'bags_per_acre': 2.0, 'kg_per_acre': null, 'timing': 'at sowing'},
          ],
        },
      ],
      'warnings': ['N from OM: estimated'],
      'warnings_text': ['نائٹروجن کا اندازہ'],
      'needs_input': ['crop', 'confirm ec'],
      'needs_input_text': ['کھاد کا پلان دیکھنے کے لیے اپنی فصل چنیں۔'],
      'overall': 'Low',
      'lang': 'ur',
    };

    test('parses rows, advice and products', () {
      final r = AnalysisResult.fromJson(json);
      expect(r.results.single.colour, 'red');
      expect(r.results.single.statusText, 'کم');
      expect(r.advice.single.products.single.bagsPerAcre, 2.0);
      expect(r.advice.single.textEn, startsWith('Wheat'));
      expect(r.overall, 'Low');
      expect(r.warningsText, ['نائٹروجن کا اندازہ']);
    });

    test('crop prompt and values to confirm come from needs_input', () {
      final r = AnalysisResult.fromJson(json);
      expect(r.needsCrop, isTrue);
      expect(r.toConfirm, ['ec']);
      expect(r.needsInputText, hasLength(1));
    });

    test('saved analysis and history row', () {
      final a = SoilAnalysis.fromJson({
        'id': 'a1', 'farm_plot_id': 'p1', 'plot_name': 'North', 'input_type': 'scan', 'crop': 'wheat',
        'sample_date': '2026-10-02', 'values': {'ph': 8.2}, 'result': json, 'created_at': '2026-12-04T07:47:08',
      });
      expect(a.inputType, 'scan');
      expect(a.result.overall, 'Low');
      final row = SoilAnalysisSummary.fromJson({
        'id': 'a1', 'created_at': '2026-12-04T07:47:08', 'input_type': 'manual', 'overall': 'Medium',
        'overall_text': 'درمیانی',
        'summary': {'om_pct': 0.6, 'ph': 8.1, 'ece': {'value': 2.1, 'status': 'Medium', 'colour': 'amber'}},
      });
      expect(row.summary['ph']!.value, 8.1);
      expect(row.summary['ece']!.colour, 'amber');
      expect(row.overallText, 'درمیانی');
    });
  });

  group('area estimate (FR2.8)', () {
    test('Bahawalpur example: disclaimer, sources and sample counts', () {
      final a = AreaEstimate.fromJson({
        'available': true, 'district': 'Bahawalpur', 'tehsil': 'Bahawalpur', 'lang': 'ur',
        'disclaimer': 'یہ آپ کے علاقے کا اندازہ ہے',
        'soil_type': {
          'class': 'light', 'text': 'ریتلی میرا', 'confidence': 'high', 'basis': 'survey',
          'source': {'id': 'S20', 'n_samples': null, 'period': 'pre-2019'},
        },
        'ph': {
          'basis': 'district_survey', 'confidence': 'medium', 'mean': 8.09, 'pct_above_8_5': 5.0,
          'district_average': {'value': 8.3, 'unit': 'pH', 'n_tests': 8175, 'method': '1:2.5 water', 'source': {'id': 'S25'}},
          'source': {'id': 'S11', 'n_samples': '2600', 'period': '2011-2013'},
        },
        'sodic_risk': {'level': 'medium', 'pct': 5.0, 'rule': 'pH > 8.5', 'source': {'id': 'S11'}},
        'salinity_average': {'value': 0.74, 'unit': 'dS/m', 'n_tests': 8174, 'class_text': 'ہلکا شور زدہ', 'source': {'id': 'S25'}},
        'nutrients_low_share': {
          'om': {'pct_low': 96.0, 'basis': 'district_survey', 'source': {'id': 'S11'},
                 'district_average': {'value': 0.5, 'unit': '%', 'n_tests': 8143, 'class': 'poor', 'source': {'id': 'S25'}}},
          'p': {'pct_low': 63.0, 'basis': 'district_survey'},
          'k': {'pct_low': 14.0, 'basis': 'district_survey'},
        },
        'micronutrients': {'text': 'زنک اور بوران اکثر کم'},
        'rainfall': {'annual_mm': 139, 'source': {'id': 'WorldClim 2.1'}},
        'cotton_zone': 'markazi',
      });
      expect(a.available, isTrue);
      expect(a.disclaimer, isNotEmpty);
      expect(a.soilTypeText, 'ریتلی میرا');
      expect(a.phMean, 8.09);
      expect(a.phSource.nSamples, '2600');
      expect(a.phAverage!.nTests, 8175);
      expect(a.sodicLevel, 'medium');
      expect(a.salinity!.classText, 'ہلکا شور زدہ');
      expect([for (final n in a.nutrients) n.key], ['om', 'p', 'k']);
      expect(a.nutrients.first.average!.classText, 'poor');
      expect(a.rainfallMm, 139);
      expect(a.rainfallSource, 'WorldClim 2.1');
    });

    test('outside Punjab', () {
      final a = AreaEstimate.fromJson({'available': false, 'reason': 'outside_punjab', 'message': 'Punjab only'});
      expect(a.available, isFalse);
      expect(a.message, 'Punjab only');
    });

    test('unknown sodic risk defaults to "unknown"', () {
      final a = AreaEstimate.fromJson({'available': true, 'disclaimer': 'd'});
      expect(a.sodicLevel, 'unknown');
      expect(a.nutrients, isEmpty);
    });
  });

  test('labs', () {
    final l = SoilLab.fromJson({
      'name': 'Soil Lab Bahawalpur', 'kind': 'divisional', 'district': 'Bahawalpur',
      'address': 'Model Town', 'phone': '062-1234567', 'distance_km': '4.2',
    });
    expect(l.kind, 'divisional');
    expect(l.distanceKm, 4.2);
  });
}
