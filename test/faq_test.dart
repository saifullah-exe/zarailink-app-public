import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/features/zarai_bot/faq.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart';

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

  testWidgets('typed Urdu question shows the matching answer', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(UncontrolledProviderScope(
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
    ));
    await tester.enterText(find.byType(TextField), 'کھاد کتنی ڈالنی ہے');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(find.text('گندم کو کھاد کتنی اور کب ڈالنی ہے؟'), findsWidgets);

    // a question handed over from the global mic is answered too
    container.read(pendingQuestionProvider.notifier).state = 'اس ہفتے بارش ہو گی کیا';
    await tester.pumpAndSettle();
    expect(find.textContaining('آپ نے پوچھا: اس ہفتے بارش'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
