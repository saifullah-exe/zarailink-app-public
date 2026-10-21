// Disease scan screen in Urdu: every class every model can return has an Urdu
// name, the fixed classifier wordings are translated, and the screen renders.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/disease_detection/context/disease_names.dart';
import 'package:zarailink_app/features/disease_detection/context/disease_rules.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';

void main() {
  final rules = DiseaseRules.parse(
      File('assets/disease_context/disease_weather_rules.json').readAsStringSync());

  List<String> labels(String path) => File(path)
      .readAsLinesSync()
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();

  final modelLabels = {
    for (final crop in CropType.values)
      if (File('assets/models/${crop.name.toLowerCase()}_labels.txt').existsSync())
        crop.name.toLowerCase(): labels('assets/models/${crop.name.toLowerCase()}_labels.txt'),
    'wheat': labels('assets/models/alternates/wheat_labels.txt'),
    'tomato_alt': labels('assets/models/alternates/tomato_labels.txt'),
  };

  modelLabels.forEach((crop, names) {
    test('every $crop class has an Urdu name', () {
      final entries = rules.crops[crop.replaceAll('_alt', '')];
      for (final raw in names) {
        final shown = raw.replaceAll('_', ' '); // how the classifiers format it
        expect(diseaseLabel(shown, entries, 'ur'), isNot(shown), reason: raw);
      }
    });
  });

  test('display names with notes in brackets are translated', () {
    expect(diseaseLabel('Leaf Spot (Sigatoka-type)', rules.crops['banana'], 'ur'),
        'پتوں کے دھبے (سگاٹوکا)');
    expect(diseaseLabel('Panama Wilt (Fusarium)', rules.crops['banana'], 'ur'), 'پانامہ مرجھاؤ');
    expect(diseaseLabel('Gall Midge (Leaf Galls)', rules.crops['mango'], 'ur'), 'گال مڈج');
  });

  test('fixed wordings: not sure, healthy, possible', () {
    expect(diseaseLabel('Not sure - confirm with an expert', null, 'ur'),
        'بیماری واضح نہیں ہوئی - کسی ماہر سے تصدیق کریں');
    expect(diseaseLabel('Healthy - no disease found (check the leaf yourself)', null, 'ur'),
        startsWith('صحت مند'));
    expect(
        diseaseLabel('Possible Leaf Curl (virus or mites) - confirm with an expert',
            rules.crops['chilli'], 'ur'),
        startsWith('ممکنہ پتا مروڑ'));
  });

  test('English and unknown labels are left as they are', () {
    expect(diseaseLabel('Yellow Rust', rules.crops['wheat'], 'en'), 'Yellow Rust');
    expect(diseaseLabel('Something new', rules.crops['wheat'], 'ur'), 'Something new');
  });

  testWidgets('scan screen renders in Urdu', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1080, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(393, 873),
        builder: (_, _) => const MaterialApp(
          locale: Locale('ur'),
          supportedLocales: [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: DiseaseScanScreen(),
        ),
      ),
    ));
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('🌾 گندم کی بیماری کی جانچ'), findsOneWidget);
    expect(find.text('فصل منتخب کریں'), findsOneWidget);
    expect(find.text('کیمرہ'), findsOneWidget);
    expect(find.text('گیلری'), findsOneWidget);
    expect(find.text('Select Crop Model'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
