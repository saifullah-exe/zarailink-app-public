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

    // Tap dropdown to open and verify items appear without overflow
    await tester.tap(find.byType(DropdownButton<CropType>));
    await tester.pumpAndSettle();

    // Verify Tomato and Cotton options appear in the dropdown list
    expect(find.text('Tomato (ٹماٹر)'), findsAtLeastNWidgets(1));
    expect(find.text('Cotton (کپاس)'), findsAtLeastNWidgets(1));

    // Tap Cotton in the menu
    await tester.tap(find.text('Cotton (کپاس)').last);
    await tester.pumpAndSettle();

    // Verify AppBar updated to Cotton
    expect(find.textContaining('Cotton Disease Scanner'), findsOneWidget);
  });

  testWidgets('Dropdown and UI render without overflow on narrow screens', (WidgetTester tester) async {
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

    // Open dropdown and ensure no overflow on narrow 320px screen
    await tester.tap(find.byType(DropdownButton<CropType>));
    await tester.pumpAndSettle();

    expect(find.text('Tomato (ٹماٹر)'), findsAtLeastNWidgets(1));
    await tester.tap(find.text('Tomato (ٹماٹر)').last);
    await tester.pumpAndSettle();
  });
}
