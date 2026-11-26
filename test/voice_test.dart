import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/voice/intent_router.dart';
import 'package:zarailink_app/core/voice/voice_confirm.dart';
import 'package:zarailink_app/core/voice/voice_mic_button.dart';
import 'package:zarailink_app/core/voice/voice_service.dart';
import 'package:zarailink_app/core/voice/mandate_parser.dart';
import 'package:zarailink_app/features/marketplace/screens/ListingDetails.dart';

void main() {
  test('without VOICE_API_URL the mic never invents a transcript', () async {
    // the old mock always "heard" منڈی, so every command opened the marketplace
    final voice = ProviderContainer().read(voiceServiceProvider);
    expect(voice.transcribe(File('unused.wav')), throwsA(isA<VoiceNotConfigured>()));
    expect(await voice.speak('سلام'), isNull);
  });

  group('intent exactness', () {
    test('exact keyword is not questioned', () {
      final m = matchIntentDetailed('منڈی کھولو')!;
      expect(m.intent, VoiceIntent.marketplace);
      expect(m.exact, isTrue);
    });
    test('one-letter STT slip is matched but must be confirmed', () {
      final m = matchIntentDetailed('ماندی کھولو')!; // Whisper turbo's spelling of منڈی
      expect(m.intent, VoiceIntent.marketplace);
      expect(m.exact, isFalse);
    });
    test('everyday words one letter from a keyword are not matched', () {
      expect(matchIntentDetailed('قسمت'), isNull); // "fate", not قیمت (price)
      // "go back" is the back command, never بیچنے (sell)
      expect(matchIntentDetailed('پیچھے جاؤ')?.intent, VoiceIntent.back);
    });
  });

  group('SilenceDetector', () {
    Duration ms(int n) => Duration(milliseconds: n);
    test('never stops before the farmer has spoken', () {
      final d = SilenceDetector();
      for (var t = 0; t <= 5000; t += 200) {
        expect(d.update(-60, ms(t)), isFalse);
      }
    });
    test('a short pause mid-sentence does not stop it', () {
      final d = SilenceDetector();
      expect(d.update(-20, ms(0)), isFalse); // speaking
      expect(d.update(-55, ms(200)), isFalse); // pause starts
      expect(d.update(-55, ms(1000)), isFalse); // 0.8 s quiet
      expect(d.update(-20, ms(1200)), isFalse); // speaking again resets
      expect(d.update(-55, ms(1400)), isFalse);
    });
    test('stops 1.2 s after speech ends', () {
      final d = SilenceDetector();
      d.update(-20, ms(0));
      d.update(-55, ms(200));
      expect(d.update(-55, ms(1200)), isFalse);
      expect(d.update(-55, ms(1400)), isTrue);
    });
  });

  group('offerReply', () {
    const cases = {
      'آفر قبول کرو': OfferReply.accept,
      'ٹھیک ہے، منظور ہے': OfferReply.accept,
      'ایہہ آفر منظور کرو': OfferReply.accept, // Punjabi
      'یہ آفر مسترد کر دو': OfferReply.reject,
      'منظور نہیں': OfferReply.reject, // refusal wins
      'ایہہ آفر نہ منو': OfferReply.reject, // Punjabi "don't accept"
      'جی': OfferReply.accept, // polite yes to a confirmation question
      'جی نہیں': OfferReply.reject, // polite no
    };
    cases.forEach((text, want) => test(text, () => expect(offerReply(text), want)));
    test('unrelated speech', () => expect(offerReply('منڈی کھولو'), isNull));
  });

  group('parseMandate', () {
    test('full Urdu listing sentence', () {
      final d = parseMandate('پچاس من گندم، کم از کم قیمت تین ہزار روپے فی من، ڈیڈ لائن پانچ دن');
      expect(d.crop, 'wheat');
      expect(d.quantityKg, 2000);
      expect(d.reservationPrice, 3000);
      expect(d.priceUnit, 'maund');
      expect(d.deadlineDays, 5);
    });
    test('Punjabi wording', () {
      final d = parseMandate('پنجاہ من کنک ویچݨی اے، گھٹ توں گھٹ قیمت تِن ہزار روپئے فی من');
      expect(d.quantityKg, 2000);
      expect(d.reservationPrice, 3000);
    });
    test('per-kg price converts to per maund', () {
      final d = parseMandate('کم از کم قیمت دو سو روپے فی کلو');
      expect(d.perMaund(d.reservationPrice), 8000);
    });
    test('greeting gives nothing', () => expect(parseMandate('السلام علیکم').isEmpty, isTrue));
  });

  group('mandateSummaryUrdu', () {
    test('reads back what was understood', () {
      final d = parseMandate('پچاس من گندم، کم از کم قیمت تین ہزار روپے فی من، ڈیڈ لائن پانچ دن');
      expect(mandateSummaryUrdu(d), '50 من گندم، کم از کم قیمت 3000 روپے فی من، آخری تاریخ 5 دن۔');
    });
    test('empty draft gives empty summary', () => expect(mandateSummaryUrdu(MandateDraft()), ''));
  });

  testWidgets('create listing screen renders the voice fill card in Urdu', (tester) async {
    tester.view.physicalSize = const Size(1179, 2556);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(
      child: ScreenUtilInit(
        designSize: const Size(393, 873),
        builder: (_, child) => MaterialApp(
          locale: const Locale('ur'),
          supportedLocales: const [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: child,
        ),
        child: Listingdetails(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('بول کر فارم بھریں'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (button, want) in [('ہاں', true), ('نہیں', false)]) {
    testWidgets('confirmByVoice returns $want when "$button" is tapped', (tester) async {
      bool? answer;
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: const Locale('ur'),
          supportedLocales: const [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => answer = await confirmByVoice(context, 'کیا آپ منڈی کھولنا چاہتے ہیں؟'),
              child: const Text('ask'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('ask'));
      await tester.pumpAndSettle();
      expect(find.text('کیا آپ منڈی کھولنا چاہتے ہیں؟'), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect(answer, want);
    });
  }
}
