import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/wheat_disease_classifier.dart';

void main() {
  test('CropType enum defines Wheat, Tomato, and Cotton properly', () {
    expect(CropType.values,
        containsAll([CropType.wheat, CropType.tomato, CropType.cotton]));
    expect(CropType.wheat.name, 'Wheat');
    expect(CropType.wheat.emoji, '🌾');
    expect(CropType.tomato.name, 'Tomato');
    expect(CropType.tomato.emoji, '🍅');
    expect(CropType.tomato.urduName, 'ٹماٹر');
    expect(CropType.cotton.name, 'Cotton');
    expect(CropType.cotton.emoji, '🌿');
    expect(CropType.cotton.urduName, 'کپاس');
  });

  test('DiseasePrediction data class holds results properly', () {
    final pred = DiseasePrediction(
      label: 'Bacterial Leaf Blight',
      confidence: 0.945,
      topPredictions: [
        const MapEntry('Bacterial Leaf Blight', 0.945),
        const MapEntry('Brown Spot', 0.035),
        const MapEntry('Healthy', 0.020),
      ],
    );

    expect(pred.label, 'Bacterial Leaf Blight');
    expect(pred.confidence, 0.945);
    expect(pred.topPredictions.length, 3);
    expect(pred.toString(), contains('94.5%'));
  });

  testWidgets('DiseaseScanScreen renders scanner UI with crop selector and supports Cotton', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(ProviderScope(child:
      ScreenUtilInit(
        designSize: const Size(393, 873),
        builder: (context, child) => const MaterialApp(
          home: DiseaseScanScreen(),
        ),
      ),
    ));

    // Initial frame
    await tester.pump();

    // Verify AppBar and selector elements
    expect(find.textContaining('Disease Scanner'), findsOneWidget);
    expect(find.text('Select Crop Model'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Gallery'), findsOneWidget);

    // Every crop is a chip in the rail, named in both languages for screen readers
    expect(find.bySemanticsLabel('Tomato (ٹماٹر)'), findsOneWidget);
    expect(find.bySemanticsLabel('Cotton (کپاس)'), findsOneWidget);

    // Tap the Cotton chip
    await tester.ensureVisible(find.bySemanticsLabel('Cotton (کپاس)'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Cotton (کپاس)'));
    await tester.pumpAndSettle();

    // Verify AppBar updated to Cotton
    expect(find.textContaining('Cotton Disease Scanner'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('Crop rail and UI render without overflow on narrow screens', (WidgetTester tester) async {
    final semantics = tester.ensureSemantics();
    tester.view.physicalSize = const Size(320, 600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(ProviderScope(child:
      ScreenUtilInit(
        designSize: const Size(320, 600),
        builder: (context, child) => const MaterialApp(
          home: DiseaseScanScreen(),
        ),
      ),
    ));

    await tester.pump();
    expect(find.text('Select Crop Model'), findsOneWidget);

    // Pick a crop from the rail; no overflow on a narrow 320px screen
    expect(find.bySemanticsLabel('Tomato (ٹماٹر)'), findsOneWidget);
    await tester.ensureVisible(find.bySemanticsLabel('Tomato (ٹماٹر)'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Tomato (ٹماٹر)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Tomato Disease Scanner'), findsOneWidget);
    semantics.dispose();
  });
}
