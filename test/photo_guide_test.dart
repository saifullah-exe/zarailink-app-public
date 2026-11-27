// Photo guide: opens with the disease check (unless turned off), reads in
// English and Urdu, and can be reopened from the scan screen.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/disease_detection/providers/photo_guide_provider.dart';
import 'package:zarailink_app/features/disease_detection/screens/disease_scan_screen.dart';
import 'package:zarailink_app/features/disease_detection/screens/photo_guide_screen.dart';
import 'package:zarailink_app/features/home/MainPage.dart';

Widget _app(Widget home, {String lang = 'en'}) {
  currentLang = lang;
  return ProviderScope(
    child: ScreenUtilInit(
      designSize: const Size(393, 873),
      builder: (_, _) => MaterialApp(
        locale: Locale(lang),
        supportedLocales: const [Locale('ur'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: home,
      ),
    ),
  );
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);
}

/// Opens the guide on top of a blank page, as the app does.
class _Opener extends ConsumerWidget {
  const _Opener();
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        body: Center(
          child: TextButton(onPressed: () => maybeOpenPhotoGuide(context, ref), child: const Text('open')),
        ),
      );
}

void main() {
  test('every step has English and Urdu text', () {
    for (var i = 1; i <= 8; i++) {
      for (final part in ['t', 'b']) {
        currentLang = 'en';
        final en = tr('ps_s${i}_$part');
        currentLang = 'ur';
        final ur = tr('ps_s${i}_$part');
        expect(en, isNot('ps_s${i}_$part'));
        expect(ur, isNot(en));
      }
    }
    currentLang = 'ur';
  });

  for (final (lang, title, start) in [
    ('en', 'How to take the photo', 'Start scanning'),
    ('ur', 'صحیح تصویر لینے کا طریقہ', 'جانچ شروع کریں'),
  ]) {
    testWidgets('guide renders in $lang', (tester) async {
      SharedPreferences.setMockInitialValues({});
      _phone(tester);
      await tester.pumpWidget(_app(const PhotoGuideScreen(), lang: lang));
      await tester.pump();
      expect(find.text(title), findsOneWidget);
      expect(find.text(start), findsOneWidget);
      await tester.scrollUntilVisible(find.text(tr('ps_s1_t')), 300);
      expect(find.text(tr('ps_s1_b')), findsOneWidget);
      await tester.scrollUntilVisible(find.text(tr('ps_s8_t')), 300);
      expect(find.text(tr('ps_s8_b')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('opens until turned off, and the choice is saved', (tester) async {
    SharedPreferences.setMockInitialValues({});
    _phone(tester);
    await tester.pumpWidget(_app(const _Opener()));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoGuideScreen), findsOneWidget);

    await tester.tap(find.text('Do not show these steps every time'));
    await tester.pump();
    expect(find.text('You can open them again from the scan screen.'), findsOneWidget);
    await tester.tap(find.text('Start scanning'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoGuideScreen), findsNothing);
    expect((await SharedPreferences.getInstance()).getBool('ds_photo_guide_hidden'), isTrue);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoGuideScreen), findsNothing);
  });

  testWidgets('stays closed when turned off earlier', (tester) async {
    SharedPreferences.setMockInitialValues({'ds_photo_guide_hidden': true});
    _phone(tester);
    await tester.pumpWidget(_app(const _Opener()));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoGuideScreen), findsNothing);
  });

  testWidgets('opening the disease tab shows the guide first', (tester) async {
    SharedPreferences.setMockInitialValues({});
    _phone(tester);
    await tester.pumpWidget(_app(const MainPage()));
    await tester.pump();
    expect(find.byType(PhotoGuideScreen), findsNothing);

    await tester.tap(find.text('Disease').last);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PhotoGuideScreen), findsOneWidget);
  });

  testWidgets('scan screen reopens the guide', (tester) async {
    SharedPreferences.setMockInitialValues({'ds_photo_guide_hidden': true});
    _phone(tester);
    await tester.pumpWidget(_app(const DiseaseScanScreen()));
    await tester.pump();
    // The page scrolls; the crop rail inside it is a second, sideways scrollable.
    await tester.scrollUntilVisible(find.text('How to take a good photo'), 200,
        scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('How to take a good photo'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PhotoGuideScreen), findsOneWidget);
  });
}
