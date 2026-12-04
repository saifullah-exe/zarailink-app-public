import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zarailink_app/core/l10n/app_strings.dart';
import 'package:zarailink_app/features/zarai_bot/models/chat_models.dart';
import 'package:zarailink_app/features/zarai_bot/services/assistant_service.dart';

// ZaraiDost (SDS FR3.3, Fig 3.7): reply parsing, retry-then-offline, and
// the on-phone answers built from the app context packet.

DostRequest req(String q, {Map<String, dynamic> ctx = const {}, String lang = 'ur'}) =>
    DostRequest(conversationId: 'c1', message: q, lang: lang, history: const [], context: ctx);

class _Flaky implements DostService {
  final Object error;
  int calls = 0;
  _Flaky(this.error);
  @override
  Future<ChatMessage> ask(DostRequest r) async {
    calls++;
    throw error;
  }
}

class _OkAfterOne implements DostService {
  int calls = 0;
  @override
  Future<ChatMessage> ask(DostRequest r) async {
    if (calls++ == 0) throw const SocketException('down');
    return parseReply({'answer': 'ok', 'source': 'llm'}, id: 'r')!;
  }
}

const focusWheat = {
  'focus_crop': {
    'crop_id': 'crop-1',
    'crop': 'Wheat',
    'stage': 'Tillering',
    'days_since_sowing': 30,
    'stage_tip': 'Give first irrigation now.',
    'next_irrigation': {
      'name': 'First irrigation (crown root)',
      'due_date': '2026-11-16',
      'in_days': 0,
      'state': 'postponed',
    },
    'fertiliser_due': [
      {'name': 'Urea, 1st split', 'due_date': '2026-11-16', 'detail': '1 bag urea per acre with the first water'},
    ],
    'watch_for_now': ['Yellow rust', 'Aphid'],
    'harvest_window': '2027-03-25 – 2027-04-14',
  },
  'crops': [
    {'crop_id': 'crop-1', 'crop': 'Wheat'},
  ],
};

void main() {
  setUp(() => currentLang = 'ur');

  group('parseReply', () {
    test('keeps known actions, drops unknown ones, caps lists', () {
      final m = parseReply({
        'data': {
          'answer': 'Spray now.',
          'key_points': ['a', 'b', 'c', 'd', 'e', 'f'],
          'actions': [
            {'type': 'open_disease_scan', 'crop': 'Wheat'},
            {'type': 'delete_account'},
            {'type': 'open_mandi'},
          ],
          'sources': [
            {'id': 'wheat', 'title': 'Wheat guide'},
          ],
          'source': 'llm',
        },
      }, id: 'x');
      expect(m, isNotNull);
      expect(m!.keyPoints.length, 5);
      expect(m.actions.map((a) => a.type), [DostActionType.openDiseaseScan, DostActionType.openMandi]);
      expect(m.actions.first.crop, 'Wheat');
      expect(m.sources.single.title, 'Wheat guide');
      expect(m.source, AnswerSource.llm);
    });

    test('an empty answer is rejected', () {
      expect(parseReply({'answer': '  '}, id: 'x'), isNull);
      expect(parseReply('nonsense', id: 'x'), isNull);
    });

    test('messages survive a save / restore', () {
      final m = parseReply({
        'answer': 'x',
        'actions': [
          {'type': 'open_crop_dashboard', 'crop_id': 'c9'},
        ],
      }, id: 'id1')!;
      final back = ChatMessage.fromJson(m.toJson());
      expect(back.actions.single.cropId, 'c9');
      expect(back.text, 'x');
    });
  });

  group('RobustDost (retry once after 3 s, then offline)', () {
    test('network failure: two tries, then an offline answer', () async {
      final remote = _Flaky(const SocketException('down'));
      final m = await RobustDost(remote: remote, retryAfter: Duration.zero).ask(req('کھاد کتنی ڈالنی ہے'));
      expect(remote.calls, 2);
      expect(m.source, AnswerSource.offline);
      expect(m.text, isNotEmpty);
    });

    test('a refused request (4xx) is not retried', () async {
      final remote = _Flaky(const DostUnavailable('brain 401'));
      await RobustDost(remote: remote, retryAfter: Duration.zero).ask(req('سلام'));
      expect(remote.calls, 1);
    });

    test('the retry can succeed', () async {
      final remote = _OkAfterOne();
      final m = await RobustDost(remote: remote, retryAfter: Duration.zero).ask(req('سلام'));
      expect(remote.calls, 2);
      expect(m.text, 'ok');
    });

    test('no server at all: offline answer', () async {
      final m = await const RobustDost().ask(req('سلام'));
      expect(m.source, AnswerSource.offline);
    });
  });

  group('offline answers from the app context', () {
    test('topics and crops are recognised in Urdu, Punjabi and Roman Urdu', () {
      expect(OfflineDost.topicOf('گندم کو پانی کب لگاؤں'), 'irrigation');
      expect(OfflineDost.topicOf('kanak nu pani kado'), 'irrigation');
      expect(OfflineDost.topicOf('یوریا کب ڈالوں'), 'fertilizer');
      expect(OfflineDost.cropIn('کنک نوں پانی'), 'Wheat');
      expect(OfflineDost.cropIn('meri kapas'), 'Cotton');
    });

    test('irrigation question uses the focus crop schedule, and says it is postponed', () {
      final m = OfflineDost.answer('پانی کب لگاؤں', focusWheat, 'ur');
      expect(m.text, contains('2026-11-16'));
      expect(m.text, contains(tr('dost_off_irr_hold')));
      expect(m.actions.single.type, DostActionType.openCropDashboard);
      expect(m.actions.single.cropId, 'crop-1');
    });

    test('fertiliser question lists what is due', () {
      final m = OfflineDost.answer('کھاد کون سی ڈالوں', focusWheat, 'ur');
      expect(m.keyPoints.single, contains('urea'));
    });

    test('disease question names what to watch and offers a scan', () {
      final m = OfflineDost.answer('کون سی بیماری آ سکتی ہے', focusWheat, 'ur');
      expect(m.text, contains('Yellow rust'));
      expect(m.actions.first.type, DostActionType.openDiseaseScan);
    });

    test('a question about another crop does not answer from the focus crop', () {
      final m = OfflineDost.answer('کپاس کو پانی کب لگاؤں', focusWheat, 'ur');
      expect(m.text, isNot(contains('2026-11-16')));
    });

    test('mandi rates come from the context', () {
      final m = OfflineDost.answer('گندم کا ریٹ کیا ہے', {
        'mandi_rates_pkr_per_maund': [
          {'crop': 'Wheat', 'avg': 3900, 'min': 3800, 'max': 4000},
          {'crop': 'Cotton', 'avg': 8500, 'min': 8000, 'max': 9000},
        ],
      }, 'ur');
      expect(m.keyPoints.single, contains('3900'));
      expect(m.actions.single.type, DostActionType.openMarketRates);
    });

    test('no crops yet: suggests adding one', () {
      for (final q in ['کب پانی لگاؤں', 'گندم کو پانی کب لگانا چاہیے']) {
        final m = OfflineDost.answer(q, const {}, 'ur');
        expect(m.actions.map((a) => a.type), contains(DostActionType.addCrop), reason: q);
      }
    });

    test('unknown: honest "unavailable" with the FAQ link (SDS)', () {
      final m = OfflineDost.answer('xyz qwerty', const {}, 'en');
      // FAQ link first (SDS), then a way to a person (Module 13 FR13.4).
      expect(m.actions.map((a) => a.type), [DostActionType.openCommonQuestions, DostActionType.openSupport]);
    });
  });
}
