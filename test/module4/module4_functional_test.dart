// Module 4 functional tests (widget level, no phone): the disease scan screen
// and the "Weather & spray advice" card, driven the way a farmer uses them.
// Platform plugins (camera/gallery picker, GPS) are replaced by fake channels.
// Test IDs (FT-x.y) match "Module 4 Test Cases and Results.docx".
//
// Run from the app folder:  flutter test test/module4
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/disease_detection/classifiers/leaf_gate_classifier.dart' show LeafCheck;
import 'package:zarailink_app/features/disease_detection/classifiers/potato_disease_classifier.dart';
import 'package:zarailink_app/features/disease_detection/providers/disease_scan_provider.dart';
import 'package:zarailink_app/features/disease_detection/context/weather_data.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';
import 'package:zarailink_app/features/disease_detection/widgets/weather_context_card.dart';

const _geo = MethodChannel('flutter.baseflow.com/geolocator');
const _picker = MethodChannel('plugins.flutter.io/image_picker');

/// Fake GPS: [serviceOn] = phone location switch, [permission] = LocationPermission index
/// (0 denied, 1 deniedForever, 2 whileInUse).
void fakeGps({required bool serviceOn, int permission = 0}) {
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(_geo, (call) async {
    switch (call.method) {
      case 'isLocationServiceEnabled':
        return serviceOn;
      case 'checkPermission':
      case 'requestPermission':
        return permission;
    }
    return null;
  });
}

DiseasePrediction pred(String key, String label) => DiseasePrediction(
      label: label,
      confidence: 0.9,
      topPredictions: [MapEntry(label, 0.9)],
      rawTop: [MapEntry(key, 0.9), const MapEntry('Early_Blight', 0.05)],
    );

/// Saves a hot, dry week (fetched 1 h ago) as if the app had downloaded it earlier.
void saveHotDryWeather() {
  final nowUtc = DateTime.now().toUtc();
  final startWall = DateTime.utc(nowUtc.year, nowUtc.month, nowUtc.day).subtract(const Duration(days: 14));
  final times = List.generate(17 * 24, (i) => startWall.add(Duration(hours: i)));
  final d = WeatherData(
    lat: 31.5,
    lon: 74.3,
    fetchedAtUtc: nowUtc.subtract(const Duration(hours: 1)),
    utcOffsetSeconds: 5 * 3600,
    times: times,
    temp: [for (final _ in times) 35.0],
    rh: [for (final _ in times) 25.0],
    rain: [for (final _ in times) 0.0],
    wind: [for (final _ in times) 8.0],
  );
  SharedPreferences.setMockInitialValues({'disease_ctx_weather_v1': jsonEncode(d.toJson())});
}

Future<void> pumpCard(WidgetTester tester, String crop, DiseasePrediction p) async {
  await tester.pumpWidget(ProviderScope(
    child: ScreenUtilInit(
      designSize: const Size(393, 873),
      builder: (_, _) => MaterialApp(
        home: Scaffold(body: SingleChildScrollView(child: WeatherContextCard(crop: crop, prediction: p))),
      ),
    ),
  ));
  await settle(tester);
}

/// Lets real async work (asset loading, prefs, the failing backend call) finish.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 250)));
    await tester.pump(const Duration(seconds: 3));
  }
}

/// Leaf check stand-in: the native TFLite runtime is not available in widget tests.
/// [leaf] null = the leaf check fails to load.
LeafGateModel fakeGate({bool? leaf = true}) => LeafGateModel(
      load: () async {
        if (leaf == null) throw StateError('no leaf gate model');
      },
      check: (_) async => LeafCheck(leaf == true ? 0.99 : 0.01, 0.85),
      dispose: () {},
    );

Future<void> pumpScreen(WidgetTester tester, {bool? leaf = true}) async {
  tester.view.physicalSize = const Size(1080, 2600);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(ProviderScope(
    overrides: [leafGateProvider.overrideWithValue(() => fakeGate(leaf: leaf))],
    child: ScreenUtilInit(
      designSize: const Size(393, 873),
      builder: (context, child) => const MaterialApp(home: DiseaseScanScreen()),
    ),
  ));
  await settle(tester);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    fakeGps(serviceOn: false);
  });

  // ------------------------------------------------ disease scan screen
  group('FT-1 scan screen (FR4.1 photo capture, FR4.3 on-device models)', () {
    testWidgets('FT-1.1 screen opens with crop selector, Camera and Gallery buttons', (tester) async {
      await pumpScreen(tester);
      expect(find.text('Select Crop Model'), findsOneWidget);
      expect(find.text('Camera'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);
      expect(find.text('🌾 Wheat Disease Scanner'), findsOneWidget); // default crop
    });

    testWidgets('FT-1.2 all 10 crops are offered with Urdu names; choosing one switches the scanner',
        (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpScreen(tester);
      for (final crop in CropType.values.reversed) {
        final chip = find.bySemanticsLabel('${crop.name} (${crop.urduName})');
        expect(chip, findsOneWidget);
        await tester.ensureVisible(chip);
        await tester.pump();
        await tester.tap(chip);
        await tester.pumpAndSettle();
        expect(find.text('${crop.emoji} ${crop.name} Disease Scanner'), findsOneWidget);
      }
      expect(CropType.values.length, 10);
      semantics.dispose();
    });

    testWidgets('FT-1.3 model that cannot load shows "Model not ready" and a Retry button (no crash)',
        (tester) async {
      // In the test machine the TFLite native library is absent, so loading fails
      // exactly like a missing/corrupt model file on a phone.
      await pumpScreen(tester);
      expect(find.textContaining('Model not ready'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await settle(tester);
      expect(find.textContaining('Model not ready'), findsOneWidget);
    });

    testWidgets('FT-1.4 photo chosen while the model is not ready -> clear error, no result shown',
        (tester) async {
      // A real 1x1 PNG in the temp folder stands in for the farmer's photo.
      final photo = File('${Directory.systemTemp.path}/module4_leaf.png')
        ..writeAsBytesSync(base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYPgPAAEDAQAIicLsAAAAAElFTkSuQmCC'));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_picker, (call) async => photo.path);
      await pumpScreen(tester);
      await tester.ensureVisible(find.text('Gallery'));
      await tester.pump();
      await tester.tap(find.text('Gallery'));
      await settle(tester);
      expect(find.textContaining('Wheat model is not ready'), findsOneWidget);
      expect(find.textContaining('Scan Result'), findsNothing);
    });

    testWidgets('FT-1.4b leaf check cannot load -> scan refused with a clear message, no result shown',
        (tester) async {
      final photo = File('${Directory.systemTemp.path}/module4_leaf.png')
        ..writeAsBytesSync(base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYPgPAAEDAQAIicLsAAAAAElFTkSuQmCC'));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_picker, (call) async => photo.path);
      await pumpScreen(tester, leaf: null);
      await tester.ensureVisible(find.text('Gallery'));
      await tester.pump();
      await tester.tap(find.text('Gallery'));
      await settle(tester);
      expect(find.textContaining('leaf check could not start'), findsOneWidget);
      expect(find.textContaining('Scan Result'), findsNothing);
    });

    testWidgets('FT-1.4c not a crop photo (face, hand, keyboard) -> "not a crop photo" dialog with Retake, no result',
        (tester) async {
      final photo = File('${Directory.systemTemp.path}/module4_face.png')
        ..writeAsBytesSync(base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAIAAACQd1PeAAAADElEQVR4nGNgYPgPAAEDAQAIicLsAAAAAElFTkSuQmCC'));
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_picker, (call) async => photo.path);
      await pumpScreen(tester, leaf: false);
      await tester.ensureVisible(find.text('Gallery'));
      await tester.pump();
      await tester.tap(find.text('Gallery'));
      await settle(tester);
      expect(find.text('This is not a crop photo'), findsOneWidget);
      expect(find.text('Retake photo'), findsOneWidget);
      expect(find.textContaining('Scan Result'), findsNothing);
    });

    testWidgets('FT-1.5 picker failure (camera unavailable) -> error message instead of a crash', (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
          _picker, (call) async => throw PlatformException(code: 'no_available_camera'));
      await pumpScreen(tester);
      await tester.ensureVisible(find.text('Camera'));
      await tester.pump();
      await tester.tap(find.text('Camera'));
      await settle(tester);
      expect(find.textContaining('Failed to select image'), findsOneWidget);
    });

    testWidgets('FT-1.6 cancelling the picker leaves the screen unchanged', (tester) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(_picker, (call) async => null);
      await pumpScreen(tester);
      await tester.ensureVisible(find.text('Gallery'));
      await tester.pump();
      await tester.tap(find.text('Gallery'));
      await settle(tester);
      expect(find.textContaining('Failed to select image'), findsNothing);
      expect(find.textContaining('Wheat model is not ready'), findsNothing);
    });
  });

  // --------------------------------------------- weather & spray card
  group('FT-2 weather & spray advice card (FE-3/FE-4 context, FE-7 offline fallback)', () {
    testWidgets('FT-2.1 opens in Urdu; EN button switches to English and the choice is remembered',
        (tester) async {
      await pumpCard(tester, 'potato', pred('Late_Blight', 'Late Blight'));
      expect(find.text('موسم اور اسپرے کا مشورہ'), findsOneWidget);
      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(find.text('Weather & spray advice'), findsOneWidget);
      final prefs = await tester.runAsync(SharedPreferences.getInstance);
      expect(prefs!.getString('disease_ctx_lang'), 'en');
    });

    testWidgets('FT-2.2 no saved weather and phone location off -> "location is off" + Try again',
        (tester) async {
      await pumpCard(tester, 'potato', pred('Late_Blight', 'Late Blight'));
      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(find.textContaining("The phone's location is off"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
    });

    testWidgets('FT-2.3 location permission not given -> "Allow location" button', (tester) async {
      fakeGps(serviceOn: true, permission: 0);
      await pumpCard(tester, 'potato', pred('Late_Blight', 'Late Blight'));
      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(find.textContaining('Allow location to get advice'), findsOneWidget);
      expect(find.text('Allow location'), findsOneWidget);
    });

    testWidgets('FT-2.4 permission blocked for ever -> "Open settings" button', (tester) async {
      fakeGps(serviceOn: true, permission: 1);
      await pumpCard(tester, 'potato', pred('Late_Blight', 'Late Blight'));
      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(find.textContaining('Location permission is turned off'), findsOneWidget);
      expect(find.text('Open settings'), findsOneWidget);
    });

    testWidgets('FT-2.5 disease + saved weather, offline: weather, verdict, spray advice and standard wording',
        (tester) async {
      saveHotDryWeather();
      await pumpCard(tester, 'potato', pred('Late_Blight', 'Late Blight'));
      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(find.text("Last week's weather"), findsOneWidget);
      expect(find.text('Weather does not favour this'), findsOneWidget); // hot, dry -> late blight unlikely
      expect(find.text('Spraying'), findsOneWidget);
      expect(find.text('Keep watch'), findsNothing);
      expect(find.textContaining('wording: standard'), findsOneWidget); // backend not reachable
      expect(find.textContaining('This advice does not change the diagnosis'), findsOneWidget);
    });

    testWidgets('FT-2.6 Healthy result -> "Keep watch" line, no verdict, no spray advice', (tester) async {
      saveHotDryWeather();
      await pumpCard(tester, 'potato', pred('Healthy', kPotatoHealthyLabel));
      await tester.tap(find.text('EN'));
      await tester.pump();
      expect(find.text('Keep watch'), findsOneWidget);
      expect(find.text('Spraying'), findsNothing);
      expect(find.text('Weather does not favour this'), findsNothing);
    });

    testWidgets('FT-2.7 crop without weather rules -> card is not shown', (tester) async {
      await pumpCard(tester, 'rice', pred('Blast', 'Blast'));
      expect(find.text('موسم اور اسپرے کا مشورہ'), findsNothing);
      expect(find.text('Weather & spray advice'), findsNothing);
    });
  });
}
