import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/errors/app_error.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/shared/widgets/widgets.dart';

void main() {
  tearDown(() => currentLang = 'ur');

  group('describeError', () {
    setUp(() => currentLang = 'en');

    test('network problems can be retried', () {
      expect(describeError(const SocketException('no route')).message, tr('err_offline'));
      expect(describeError(TimeoutException('slow')).title, tr('err_t_slow'));
      expect(describeError(const SocketException('x')).canRetry, isTrue);
    });

    test('status codes', () {
      expect(describeError(const ApiException(401, 'Not authenticated')).message, tr('err_session'));
      expect(describeError(const ApiException(404, 'Thread not found')).message, tr('err_not_found'));
      expect(describeError(const ApiException(503, '')).canRetry, isTrue);
      expect(describeError(const ApiException(413, 'too big')).message, tr('err_too_large'));
    });

    test("the backend's known messages get their own words", () {
      expect(describeError(const ApiException(400, 'Only the farmer can confirm a deal')).message, tr('err_only_farmer'));
      expect(describeError(const ApiException(409, 'Offer is no longer pending')).message, tr('err_offer_gone'));
      expect(describeError(const ApiException(403, "Farmers can't buy")).message, tr('err_cannot_buy_own'));
      expect(describeError(const ApiException(429, 'OTP already sent')).message, tr('err_otp_wait'));
    });

    test('a generic answer keeps the server text as a small detail', () {
      final e = describeError(const ApiException(409, 'Something odd happened'));
      expect(e.message, tr('err_conflict'));
      expect(e.detail, 'Something odd happened');
      // known messages do not repeat the English text
      expect(describeError(const ApiException(400, 'Only the farmer can confirm a deal')).detail, isNull);
    });

    test('old-style Exception("ApiException(...)") text still maps', () {
      expect(describeError(Exception('ApiException(401): expired')).message, tr('err_session'));
    });

    test('Urdu', () {
      currentLang = 'ur';
      final e = describeError(const SocketException('no route'));
      expect(e.title, 'انٹرنیٹ نہیں ہے');
      expect(e.message, contains('وائی فائی'));
    });

    test('an AppError passes through unchanged', () {
      const a = AppError(title: 'T', message: 'M');
      expect(identical(describeError(a), a), isTrue);
    });
  });

  group('showZErrorDialog', () {
    Future<BuildContext> pump(WidgetTester tester, String lang) async {
      currentLang = lang;
      late BuildContext ctx;
      await tester.pumpWidget(ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (_, _) => MaterialApp(
          locale: Locale(lang),
          supportedLocales: const [Locale('ur'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(builder: (c) {
            ctx = c;
            return const Scaffold();
          }),
        ),
      ));
      return ctx;
    }

    testWidgets('English: title, message, Try again calls back', (tester) async {
      final ctx = await pump(tester, 'en');
      var retried = 0;
      showZErrorDialog(ctx, const SocketException('x'), onRetry: () => retried++);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('No internet'), findsOneWidget);
      expect(find.text(tr('err_offline')), findsOneWidget);
      await tester.tap(find.text(tr('try_again')));
      await tester.pumpAndSettle();
      expect(retried, 1);
      expect(find.text('No internet'), findsNothing);
    });

    testWidgets('Urdu: right to left, OK only when retry cannot help', (tester) async {
      final ctx = await pump(tester, 'ur');
      showZErrorDialog(ctx, const ApiException(400, 'Only the farmer can confirm a deal'), onRetry: () {});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text(tr('err_only_farmer')), findsOneWidget);
      expect(find.text(tr('try_again')), findsNothing);
      expect(Directionality.of(tester.element(find.text(tr('err_only_farmer')))), TextDirection.rtl);
      await tester.tap(find.text('ٹھیک ہے'));
      await tester.pumpAndSettle();
      expect(find.text(tr('err_only_farmer')), findsNothing);
    });
  });
}
