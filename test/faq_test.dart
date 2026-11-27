import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';
import 'package:zarailink_app/features/crop/providers/crop_providers.dart';
import 'package:zarailink_app/features/zarai_bot/faq.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart';
import 'package:zarailink_app/features/zarai_bot/services/assistant_context.dart';

void main() {
  // advice rows of voice_eval/commands.csv plus app-help questions
  const cases = {
    'گندم کو پانی کب لگانا چاہیے': 'گندم کو پہلا پانی کب لگانا چاہیے؟',
    'کنک نوں پانی کدوں لانا چاہیدا اے': 'گندم کو پہلا پانی کب لگانا چاہیے؟',
    'کھاد کتنی ڈالنی ہے': 'گندم کو کھاد کتنی اور کب ڈالنی ہے؟',
    'کپاس پر سنڈی کا حملہ ہو گیا ہے': 'کپاس پر گلابی سنڈی کا حملہ ہو تو کیا کریں؟',
    'اس ہفتے بارش ہو گی کیا': 'اس ہفتے بارش ہو گی؟ موسم کہاں دیکھوں؟',
    'گندم کو پیلی کنگی لگ گئی ہے': 'گندم پر پیلی کنگی (زرد زنگ) ہو تو کیا کریں؟',
    'میں اپنی فصل کیسے بیچوں': 'ایپ پر اپنی فصل کیسے بیچوں؟',
  };
  cases.forEach((q, want) => test(q, () => expect(matchFaq(q)?.questionUr, want)));

  test('small talk is not forced onto an answer', () {
    expect(matchFaq('السلام علیکم'), isNull);
    expect(matchFaq('آپ کیسے ہیں'), isNull);
  });

  test('every entry has text in both languages and keywords', () {
    for (final e in faqEntries) {
      expect([e.questionUr, e.questionEn, e.answerUr, e.answerEn].every((s) => s.isNotEmpty), isTrue);
      expect(e.keywords, isNotEmpty);
    }
  });

  testWidgets('typed Urdu question gets the matching answer in ZaraiDost', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    // No server in tests: ZaraiDost answers on the phone (FAQ + context).
    final container = ProviderContainer(
      overrides: [
        cropsProvider.overrideWith(_NoCrops.new),
        assistantContextProvider.overrideWithValue(({String? focusCropId, required String lang}) async => {}),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: ScreenUtilInit(
          designSize: const Size(393, 873),
          builder: (_, child) => MaterialApp(
            locale: const Locale('ur'),
            supportedLocales: const [Locale('ur'), Locale('en')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: child,
          ),
          child: const Askaiscreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'کھاد کتنی ڈالنی ہے');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.text('کھاد کتنی ڈالنی ہے'), findsOneWidget); // the farmer's bubble
    expect(find.text('گندم کو کھاد کتنی اور کب ڈالنی ہے؟'), findsWidgets);

    // a question handed over from the global mic is answered too
    container.read(pendingQuestionProvider.notifier).state = 'اس ہفتے بارش ہو گی کیا';
    await tester.pumpAndSettle();
    expect(find.text('اس ہفتے بارش ہو گی کیا'), findsOneWidget);
    expect(find.text('اس ہفتے بارش ہو گی؟ موسم کہاں دیکھوں؟'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

class _NoCrops extends CropsNotifier {
  @override
  Future<List<Crop>> build() async => [];
}
