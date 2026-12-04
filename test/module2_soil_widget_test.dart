import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/models/farm_plot.dart';
import 'package:zarailink_app/features/farm/providers/plots_provider.dart';
import 'package:zarailink_app/features/soil_analysis/models/soil_models.dart';
import 'package:zarailink_app/features/soil_analysis/providers/soil_providers.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soil_entry_screen.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soil_result_screen.dart';
import 'package:zarailink_app/features/soil_analysis/screens/soilanalysis.dart' as tab;
import 'package:zarailink_app/features/soil_analysis/services/soil_service.dart';

const _plot = FarmPlot(
  id: 'p1',
  farmerId: 'f1',
  plotName: 'North field',
  areaAcres: 2.5,
  gpsLat: 29.39,
  gpsLng: 71.68,
  createdAt: '2026-11-01',
  activeCrop: PlotActiveCrop(cropId: 'c1', cropType: 'wheat'),
  latestSoil: PlotLatestSoil(analysisId: 'a1', createdAt: '2026-12-01', overall: 'Low'),
);

final _result = AnalysisResult.fromJson({
  'results': [
    {'name': 'p_mgkg', 'value': 5.5, 'status': 'Low', 'colour': 'red', 'label': 'Phosphorus', 'status_text': 'Low'},
    {'name': 'ph', 'value': 8.2, 'status': 'Medium', 'colour': 'amber', 'label': 'pH', 'status_text': 'Medium'},
  ],
  'advice': [
    {'layer': 'soil', 'text': 'Apply gypsum 2 t/acre before sowing.'},
    {
      'layer': 'crop',
      'text': 'Wheat target 64-46-25 kg/acre',
      'products': [
        {'name': 'DAP', 'bags_per_acre': 2.0, 'timing': 'at sowing'},
        {'name': 'Urea', 'kg_per_acre': 50, 'timing': 'first irrigation'},
      ],
    },
  ],
  'warnings_text': ['N estimated from OM'],
  'needs_input': ['crop'],
  'needs_input_text': ['Choose your crop to see the fertiliser plan.'],
  'overall': 'Low',
});

class _FakeSoilApi implements SoilApi {
  @override
  Future<AreaEstimate> areaEstimate({required String plotId, required String lang}) async => AreaEstimate.fromJson({
        'available': true,
        'district': 'Bahawalpur',
        'disclaimer': 'This is an estimate for your area, not a test of your field.',
        'soil_type': {'text': 'Sandy loam (light soil)', 'source': {'id': 'S20', 'period': 'pre-2019'}},
        'ph': {'mean': 8.09, 'pct_above_8_5': 5.0, 'source': {'id': 'S11', 'n_samples': '2600', 'period': '2011-2013'}},
        'sodic_risk': {'level': 'medium', 'pct': 5.0, 'source': {'id': 'S11'}},
        'nutrients_low_share': {
          'p': {'pct_low': 63.0, 'source': {'id': 'S11'}},
        },
        'rainfall': {'annual_mm': 139, 'source': {'id': 'WorldClim 2.1'}},
      });

  @override
  Future<List<SoilLab>> labs({required String plotId, int limit = 5}) async =>
      [const SoilLab(name: 'Soil & Water Testing Lab', kind: 'divisional', district: 'Bahawalpur', phone: '0621234567', distanceKm: 4.2)];

  @override
  Future<List<SoilAnalysisSummary>> history({String? plotId, required String lang}) async => [
        SoilAnalysisSummary.fromJson({
          'id': 'a1',
          'created_at': '2026-12-01T08:00:00',
          'input_type': 'scan',
          'crop': 'wheat',
          'overall': 'Low',
          'summary': {'ph': 8.2, 'om_pct': 0.5, 'p_mgkg': 5.5, 'k_mgkg': 120},
        }),
      ];

  @override
  Future<AnalysisResult> advice({required Map<String, dynamic> values, required SoilCropContext crop, String? plotId, required String lang}) async =>
      _result;

  @override
  Future<SoilAnalysis> analysis(String id, {required String lang}) async =>
      SoilAnalysis(id: id, result: _result, createdAt: '2026-12-01T08:00:00');

  @override
  Future<void> delete(String id) async {}

  @override
  Future<ParsedReport> parseReport(OcrPage page, {required String lang}) async => throw UnimplementedError();

  @override
  Future<SoilAnalysis> save({
    required Map<String, dynamic> values,
    required SoilCropContext crop,
    required String plotId,
    required String inputType,
    String? sampleDate,
    String? labName,
    required String lang,
  }) async =>
      SoilAnalysis(id: 'new', result: _result);
}

class _NoReader implements SoilReportReader {
  @override
  Future<OcrPage> read(File image) async => const OcrPage([]);
}

Future<void> _pump(WidgetTester tester, Widget home, String lang) async {
  tester.view.physicalSize = const Size(360, 760) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  currentLang = lang;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        localeProvider.overrideWith((_) => Locale(lang)),
        plotsProvider.overrideWith((_) async => const [_plot]),
        soilApiProvider.overrideWithValue(_FakeSoilApi()),
        soilReaderProvider.overrideWithValue(_NoReader()),
      ],
      child: ScreenUtilInit(
        designSize: const Size(393, 873),
        builder: (_, child) => MaterialApp(
          locale: Locale(lang),
          supportedLocales: const [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: child,
        ),
        child: home,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  for (final lang in ['en', 'ur']) {
    testWidgets('soil tab ($lang): plot, actions, area estimate with disclaimer, history, labs', (tester) async {
      await _pump(tester, const Scaffold(body: tab.SoilAnalysis()), lang);
      expect(tester.takeException(), isNull);
      expect(find.text('North field'), findsOneWidget);
      expect(find.text('This is an estimate for your area, not a test of your field.'), findsOneWidget);
      expect(find.textContaining('S11'), findsWidgets, reason: 'each value shows its source');
      await tester.scrollUntilVisible(find.text('Soil & Water Testing Lab'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Soil & Water Testing Lab'), findsOneWidget);
    });

    testWidgets('advice preview ($lang): values, crop prompt, products, save', (tester) async {
      const draft = SoilDraft(plot: _plot, values: {'ph': 8.2}, crop: SoilCropContext(), inputType: 'manual');
      await _pump(tester, SoilResultScreen.preview(draft: draft, result: _result), lang);
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Choose your crop to see the fertiliser plan.'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('DAP'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('DAP'), findsOneWidget);
      expect(find.text(tr('save')), findsOneWidget);
    });

    testWidgets('confirm screen after a scan ($lang) highlights low-confidence values', (tester) async {
      const prefill = ScanPrefill(values: {'ph': 8.2, 'ec': 1.4}, ecUnit: 'dS/m', lowConfidence: {'ec'}, unreadable: {'p_mgkg'});
      await _pump(tester, const SoilEntryScreen(plot: _plot, prefill: prefill), lang);
      expect(tester.takeException(), isNull);
      expect(find.text(tr('soil_low_conf')), findsOneWidget);
      expect(find.text(tr('soil_unreadable')), findsOneWidget);
    });
  }

  testWidgets('manual entry refuses pH 15 before calling the server', (tester) async {
    await _pump(tester, const SoilEntryScreen(plot: _plot), 'en');
    await tester.enterText(find.byType(TextField).first, '15'); // pH is the first box
    await tester.tap(find.text(tr('soil_see_advice')));
    await tester.pumpAndSettle();
    expect(find.text(tr('soil_err_ph')), findsOneWidget);
    expect(find.byType(SoilResultScreen), findsNothing);
  });
}
