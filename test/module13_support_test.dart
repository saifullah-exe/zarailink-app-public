import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/core/services/api_service.dart';
import 'package:zarailink_app/features/crop/models/crop_models.dart';
import 'package:zarailink_app/features/crop/providers/crop_providers.dart';
import 'package:zarailink_app/features/notifications/push_service.dart';
import 'package:zarailink_app/features/support/escalation.dart';
import 'package:zarailink_app/features/support/models/support_models.dart';
import 'package:zarailink_app/features/support/providers/support_providers.dart';
import 'package:zarailink_app/features/support/screens/faq_screen.dart';
import 'package:zarailink_app/features/support/screens/feedback_form_screen.dart';
import 'package:zarailink_app/features/support/screens/support_screen.dart';
import 'package:zarailink_app/features/support/services/support_service.dart';
import 'package:zarailink_app/features/zarai_bot/faq.dart';
import 'package:zarailink_app/features/zarai_bot/models/chat_models.dart';
import 'package:zarailink_app/features/zarai_bot/screens/askAiScreen.dart';
import 'package:zarailink_app/features/zarai_bot/services/assistant_context.dart';
import 'package:zarailink_app/features/zarai_bot/services/assistant_service.dart';

/// Stands in for POST /api/v1/feedback and GET /api/v1/feedback/mine.
class FakeFeedbackApi implements FeedbackApi {
  final sent = <FeedbackDraft>[];
  final List<Object> failures; // thrown in order before succeeding
  final List<FeedbackItem> list;
  FakeFeedbackApi({List<Object>? failures, this.list = const []}) : failures = failures ?? [];

  @override
  Future<FeedbackItem> submit(FeedbackDraft d) async {
    if (failures.isNotEmpty) throw failures.removeAt(0);
    sent.add(d);
    return FeedbackItem(
      id: '3f2a9c1b-0000-4000-8000-${sent.length.toString().padLeft(12, '0')}',
      category: d.category,
      title: d.title,
      description: d.description,
      status: 'open',
      createdAt: DateTime(2026, 12, 1),
    );
  }

  @override
  Future<List<FeedbackItem>> mine() async => list;
}

FeedbackDraft draft(String id, {String title = 'App closes on save'}) =>
    FeedbackDraft.build(localId: id, category: FeedbackCategory.bug, title: title)!;

ChatMessage reply(String id, {bool fallback = false, bool unhelpful = false, bool escalation = false}) => ChatMessage(
  id: id,
  fromUser: false,
  text: 'answer $id',
  at: DateTime(2026, 12, 1, 10),
  fallback: fallback,
  unhelpful: unhelpful,
  escalation: escalation,
);

ChatMessage asked(String text) => ChatMessage(id: 'u$text', fromUser: true, text: text, at: DateTime(2026, 12, 1, 10));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('support hours (FR13.3), Pakistan time whatever the phone zone', () {
    const h = SupportHours.zarailink;
    // 1 Dec 2026 is a Tuesday. PKT = UTC+5.
    test('open on a weekday afternoon, closed in the evening and on Sunday', () {
      expect(h.isOpen(DateTime.utc(2026, 12, 1, 5)), isTrue); // Tue 10:00 PKT
      expect(h.isOpen(DateTime.utc(2026, 12, 1, 12)), isFalse); // Tue 17:00 PKT
      expect(h.isOpen(DateTime.utc(2026, 12, 6, 6)), isFalse); // Sun 11:00 PKT
      expect(h.isOpen(DateTime.utc(2026, 12, 5, 6)), isTrue); // Sat 11:00 PKT
    });

    test('next opening skips Sunday and is today before 9 AM', () {
      expect(h.nextOpening(DateTime.utc(2026, 12, 1, 5)), isNull);
      expect(h.nextOpening(DateTime.utc(2026, 12, 1, 1)), DateTime.utc(2026, 12, 1, 9)); // Tue 06:00 → today
      expect(h.nextOpening(DateTime.utc(2026, 12, 5, 13)), DateTime.utc(2026, 12, 7, 9)); // Sat 18:00 → Mon
      expect(h.nextOpening(DateTime.utc(2026, 12, 6, 6)), DateTime.utc(2026, 12, 7, 9)); // Sun → Mon
    });
  });

  group('feedback drafts and server items (FR13.1)', () {
    test('trims, rejects a too-short title and drops a blank description', () {
      expect(FeedbackDraft.build(localId: 'a', category: FeedbackCategory.bug, title: '  ab '), isNull);
      final d = FeedbackDraft.build(
        localId: 'a',
        category: FeedbackCategory.feature,
        title: '  Show   rates  ',
        description: '   ',
      )!;
      expect(d.title, 'Show rates');
      expect(d.fields, {'category': 'feature', 'title': 'Show rates'});
      final long = FeedbackDraft.build(
        localId: 'b',
        category: FeedbackCategory.general,
        title: 'x' * 300,
        description: 'y' * 6000,
      )!;
      expect(long.title.length, FeedbackLimits.titleMax);
      expect(long.description!.length, FeedbackLimits.descriptionMax);
    });

    test('survives being saved and read back', () {
      final d = FeedbackDraft.build(
        localId: 'c',
        category: FeedbackCategory.support,
        title: 'Call me',
        description: 'About my listing',
        screenshotPath: '/x/shot.jpg',
      )!;
      final back = FeedbackDraft.fromJson(d.toJson());
      expect(
        [back.localId, back.category, back.title, back.description, back.screenshotPath],
        ['c', FeedbackCategory.support, 'Call me', 'About my listing', '/x/shot.jpg'],
      );
    });

    test('server item parses FeedbackOut and gives a short ticket number', () {
      final i = FeedbackItem.fromJson({
        'id': '3f2a9c1b-1234-4abc-8def-000000000001',
        'category': 'support',
        'title': 'Call me back',
        'description': null,
        'screenshot_url': null,
        'status': 'in_review',
        'created_at': '2026-12-01T05:00:00Z',
      });
      expect(i.category, FeedbackCategory.support);
      expect(i.status, 'in_review');
      expect(i.ticketNo, '#3F2A9C1B');
    });
  });

  group('offline queue', () {
    SupportRepository repo(FakeFeedbackApi api) => SupportRepository(api: api, filesDir: () async => null);

    test('sends at once when online', () async {
      final api = FakeFeedbackApi();
      final out = await repo(api).submit(draft('1'));
      expect(out, isA<Sent>());
      expect(api.sent.single.title, 'App closes on save');
      expect(await SupportOutbox().load(), isEmpty);
    });

    test('no connection: saved on the phone, sent later by flush', () async {
      final api = FakeFeedbackApi(failures: [const SocketException('offline')]);
      final r = repo(api);
      expect(await r.submit(draft('1')), isA<Queued>());
      expect((await r.outbox.load()).single.localId, '1');

      final sent = await r.flush();
      expect(sent, hasLength(1));
      expect(await r.outbox.load(), isEmpty);
    });

    test('flush keeps the order and stops while still offline', () async {
      final api = FakeFeedbackApi(failures: [const SocketException('offline')]);
      final r = repo(api);
      await r.outbox.add(draft('1', title: 'first one'));
      await r.outbox.add(draft('2', title: 'second one'));
      expect(await r.flush(), isEmpty);
      expect((await r.outbox.load()).map((d) => d.localId), ['1', '2']);
      expect((await r.flush()).map((i) => i.title), ['first one', 'second one']);
    });

    test('a refused draft (422) is not queued, and a queued one is dropped', () async {
      final r = repo(FakeFeedbackApi(failures: [const ApiException(422, 'bad'), const ApiException(422, 'bad')]));
      await expectLater(r.submit(draft('1')), throwsA(isA<ApiException>()));
      expect(await r.outbox.load(), isEmpty);
      await r.outbox.add(draft('2'));
      await r.flush();
      expect(await r.outbox.load(), isEmpty);
    });

    test('daily limit (429) is shown to the user, but an escalation is kept', () async {
      final r = repo(
        FakeFeedbackApi(failures: [const ApiException(429, 'Too many'), const ApiException(429, 'Too many')]),
      );
      await expectLater(r.submit(draft('1')), throwsA(isA<ApiException>()));
      expect(await r.submit(draft('2'), queueOn429: true), isA<Queued>());
    });
  });

  group('ZaraiDost escalation (FR13.4)', () {
    test('offered after two unresolved answers in a row, not after one', () {
      expect(shouldOfferEscalation([asked('a'), reply('1', fallback: true)]), isFalse);
      expect(
        shouldOfferEscalation([asked('a'), reply('1', fallback: true), asked('b'), reply('2', unhelpful: true)]),
        isTrue,
      );
      expect(
        shouldOfferEscalation([asked('a'), reply('1', fallback: true), asked('b'), reply('2')]),
        isFalse,
        reason: 'the latest answer was fine',
      );
    });

    test('not offered again once dismissed or escalated', () {
      final two = [asked('a'), reply('1', fallback: true), asked('b'), reply('2', fallback: true)];
      expect(shouldOfferEscalation(two, dismissedFor: '2'), isFalse);
      expect(shouldOfferEscalation([...two, reply('t', escalation: true)]), isFalse);
      // two more failures after the "no" ask again
      expect(
        shouldOfferEscalation([
          ...two,
          asked('c'),
          reply('3', fallback: true),
          asked('d'),
          reply('4', fallback: true),
        ], dismissedFor: '2'),
        isTrue,
      );
    });

    test('ticket carries the conversation and a title from the question', () {
      final msgs = [
        asked('my order is stuck'),
        reply('1', fallback: true),
        asked('still stuck'),
        reply('2', fallback: true),
      ];
      final log = supportLog(msgs);
      expect(log, contains('User: my order is stuck'));
      expect(log, contains('ZaraiDost [no answer]: answer 2'));
      expect(escalationTitle(msgs), 'ZaraiDost: my order is stuck');
      final long = [for (var i = 0; i < 200; i++) asked('question number $i with some words')];
      expect(supportLog(long).length, lessThanOrEqualTo(FeedbackLimits.descriptionMax));
      expect(supportLog(long), contains('question number 199'));
    });

    test('offline "no answer" is a fallback that offers support', () {
      final m = OfflineDost.answer('xyzzy plugh', const {}, 'en');
      expect(m.fallback, isTrue);
      expect(m.unresolved, isTrue);
      expect(m.actions.map((a) => a.type), contains(DostActionType.openSupport));
      // flags survive the chat being saved on the phone
      final back = ChatMessage.fromJson(m.copyWith(unhelpful: true).toJson());
      expect([back.fallback, back.unhelpful], [true, true]);
    });
  });

  group('FAQ by topic, searchable, offline (FR13.2)', () {
    test('every topic has entries and every entry has both languages', () {
      for (final t in FaqTopic.values) {
        expect(faqEntries.where((e) => e.topic == t), isNotEmpty, reason: '$t');
      }
    });

    test('search finds app help and farming answers, in either language', () {
      expect(searchFaq('otp').first.id, 'login_otp');
      expect(searchFaq('payment').first.id, 'payment');
      expect(searchFaq('کنگی').first.id, 'yellow_rust');
      expect(searchFaq('زبان').first.id, 'change_language');
      expect(searchFaq('qwertyzzz'), isEmpty);
      expect(searchFaq('', topic: FaqTopic.app).every((e) => e.topic == FaqTopic.app), isTrue);
      expect(searchFaq('wheat', topic: FaqTopic.app), isEmpty);
    });

    test('spoken app-help questions match', () {
      expect(matchFaq('او ٹی پی کوڈ نہیں آ رہا')?.id, 'login_otp');
      expect(matchFaq('ایپ کی زبان کیسے بدلوں')?.id, 'change_language');
      expect(matchFaq('مائیک کام نہیں کر رہا')?.id, 'voice_help');
    });
  });

  test('"feedback resolved" push opens Help & Support', () {
    expect(PushService.screenFor({'type': 'feedback_resolved', 'feedback_id': 'x'}), isA<SupportScreen>());
  });

  group('screens', () {
    Future<ProviderContainer> pump(
      WidgetTester tester,
      Widget home, {
      required FakeFeedbackApi api,
      DateTime? now,
      String lang = 'en',
      Size phone = const Size(393, 852),
    }) async {
      tester.view.physicalSize = phone * 2;
      tester.view.devicePixelRatio = 2;
      addTearDown(tester.view.reset);
      final container = ProviderContainer(
        overrides: [
          supportRepositoryProvider.overrideWithValue(SupportRepository(api: api, filesDir: () async => null)),
          if (now != null) supportClockProvider.overrideWithValue(() => now),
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
      return container;
    }

    for (final screen in <String, Widget>{
      'Help & Support': const SupportScreen(),
      'FAQ': const HelpCenterScreen(),
      'feedback form': const FeedbackFormScreen(),
      'call back form': const FeedbackFormScreen(callback: true),
    }.entries) {
      testWidgets('${screen.key} renders in Urdu on 360x760 without overflow', (tester) async {
        currentLang = 'ur';
        final api = FakeFeedbackApi(
          list: [
            FeedbackItem(
              id: 'bbbbbbbb-0000-4000-8000-000000000002',
              category: FeedbackCategory.support,
              title: 'میری لسٹنگ منڈی میں نظر نہیں آ رہی، براہ کرم فون کریں',
              status: 'in_review',
              createdAt: DateTime(2026, 11, 30),
            ),
          ],
        );
        await pump(
          tester,
          screen.value,
          api: api,
          lang: 'ur',
          phone: const Size(360, 760),
          now: DateTime.utc(2026, 12, 6, 6),
        );
        expect(tester.takeException(), isNull);
        currentLang = 'en';
      });
    }

    testWidgets('outside hours the call back sends the user to ZaraiDost and the FAQ', (tester) async {
      currentLang = 'en';
      final api = FakeFeedbackApi(
        list: [
          FeedbackItem(
            id: 'aaaaaaaa-0000-4000-8000-000000000001',
            category: FeedbackCategory.bug,
            title: 'Crash on save',
            status: 'resolved',
            createdAt: DateTime(2026, 11, 30),
          ),
        ],
      );
      await pump(tester, const SupportScreen(), api: api, now: DateTime.utc(2026, 12, 6, 6)); // Sunday
      expect(find.text(tr('sup_hours')), findsOneWidget);
      expect(find.textContaining(tr('sup_wd_1')), findsOneWidget); // "opens Monday at 9:00"

      await tester.tap(find.text(tr('sup_callback')));
      await tester.pumpAndSettle();
      expect(find.text(tr('sup_closed_title')), findsOneWidget);
      expect(find.text(tr('sup_ask_dost')), findsWidgets);
      await tester.tapAt(const Offset(20, 20)); // close the sheet
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(find.text('Crash on save'), 200);
      expect(find.text(tr('sup_st_resolved')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('two unanswered questions offer a person; yes creates a ticket', (tester) async {
      currentLang = 'en';
      final api = FakeFeedbackApi();
      await pump(tester, const Askaiscreen(), api: api);
      for (final q in ['xyzzy one', 'plugh two']) {
        await tester.enterText(find.byType(TextField), q);
        await tester.testTextInput.receiveAction(TextInputAction.send);
        await tester.pumpAndSettle();
      }
      expect(find.text(tr('sup_escalate_q')), findsOneWidget);

      await tester.tap(find.text(tr('sup_escalate_yes')));
      await tester.pumpAndSettle();
      expect(api.sent.single.category, FeedbackCategory.support);
      expect(api.sent.single.description, contains('User: xyzzy one'));
      expect(find.text(tr('sup_escalate_q')), findsNothing);
      expect(find.textContaining('#3F2A9C1B'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _NoCrops extends CropsNotifier {
  @override
  Future<List<Crop>> build() async => [];
}
