import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/l10n/app_strings.dart';
import '../../../core/services/api_service.dart';
import '../../../core/voice/intent_router.dart' show normalizeVoiceText;
import '../../crop/models/crop_models.dart' show newUuid;
import '../faq.dart';
import '../models/chat_models.dart';

/// Answers a ZaraiDost question.
abstract class DostService {
  Future<ChatMessage> ask(DostRequest req);
}

class DostUnavailable implements Exception {
  final String reason;
  const DostUnavailable(this.reason);
  @override
  String toString() => 'DostUnavailable($reason)';
}

/// zarai_brain directly (ZARAI_BRAIN_URL in .env: demo / development), or
/// the backend proxy POST /api/v1/advisory/chat (production: adds auth, the
/// server's own facts and the chat log).
class HttpDostService implements DostService {
  final String? brainUrl;
  final String? brainKey;
  final Duration timeout;
  final http.Client _client;

  HttpDostService({this.brainUrl, this.brainKey, this.timeout = const Duration(seconds: 30), http.Client? client})
    : _client = client ?? http.Client();

  static const proxyPath = '/api/v1/advisory/chat';

  @override
  Future<ChatMessage> ask(DostRequest req) async {
    final body = req.toJson();
    Object? json;
    if (brainUrl != null) {
      final res = await _client
          .post(
            Uri.parse('$brainUrl/api/v1/assistant/chat'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              if (brainKey != null && brainKey!.isNotEmpty) 'X-Brain-Key': brainKey!,
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
      if (res.statusCode >= 500) throw HttpException('brain ${res.statusCode}');
      if (res.statusCode != 200) throw DostUnavailable('brain ${res.statusCode}');
      json = jsonDecode(utf8.decode(res.bodyBytes));
    } else {
      json = await ApiClient.instance.post(proxyPath, body).timeout(timeout);
    }
    final msg = parseReply(json, id: newUuid(), focusCropId: req.focusCropId);
    if (msg == null) throw const DostUnavailable('empty reply');
    return msg;
  }
}

/// The phone's own answer when the server cannot be reached: built from the
/// same context packet (crop dashboards, weather, rates, deals) plus the
/// offline FAQ. Never makes up advice it does not have.
class OfflineDost implements DostService {
  const OfflineDost();

  @override
  Future<ChatMessage> ask(DostRequest req) async =>
      answer(req.message, req.context, req.lang, focusCropId: req.focusCropId);

  static const _topics = <String, List<String>>{
    'irrigation': ['پانی', 'آبپاشی', 'سیراب', 'سیرابی', 'پانڑیں', 'water', 'irrigat', 'pani', 'paani'],
    'fertilizer': ['کھاد', 'یوریا', 'ڈی اے پی', 'پوٹاش', 'fertili', 'urea', 'dap', 'khad', 'khaad'],
    'stage': ['مرحلہ', 'سٹیج', 'حالت', 'کتنے دن', 'stage', 'growth', 'marhala'],
    'harvest': ['کٹائی', 'کاٹوں', 'کاٹنی', 'برداشت', 'harvest', 'katai'],
    'sowing': ['بوائی', 'کاشت', 'بیجائی', 'بیج', 'لگاؤں', 'sow', 'plant', 'buwai', 'kasht'],
    'weather': [
      'موسم',
      'بارش',
      'کہر',
      'کورا',
      'گرمی',
      'سردی',
      'آندھی',
      'تیز ہوا',
      'weather',
      'rain',
      'frost',
      'heat',
      'mausam',
      'barish',
    ],
    'disease': [
      'بیماری',
      'کیڑا',
      'کیڑے',
      'سنڈی',
      'تیلا',
      'کنگی',
      'سپرے',
      'دوائی',
      'disease',
      'pest',
      'spray',
      'bimari',
    ],
    'price': ['ریٹ', 'قیمت', 'بھاؤ', 'منڈی', 'price', 'rate', 'mandi', 'bhao'],
    'deal': ['آرڈر', 'سودا', 'ڈیل', 'خریدار', 'ادائیگی', 'order', 'deal', 'buyer', 'payment'],
    // Last, so "آج گندم کا ریٹ" stays a price question.
    'today': [
      'کیا کام',
      'کیا کروں',
      'کیا کرنا',
      'کرنا ہے',
      'کام',
      'today',
      'to do',
      'todo',
      'what should',
      'kya karun',
      'kaam',
    ],
  };

  static const _cropWords = <String, List<String>>{
    'Wheat': ['گندم', 'کنک', 'wheat', 'gandum', 'kanak'],
    'Cotton': ['کپاس', 'کپاہ', 'نرما', 'cotton', 'kapas'],
    'Rice': ['چاول', 'دھان', 'مونجی', 'rice', 'chawal', 'dhan'],
    'Sugarcane': ['گنا', 'گنے', 'کماد', 'sugarcane', 'ganna'],
    'Maize': ['مکئی', 'مکی', 'maize', 'corn', 'makai'],
    'Potato': ['آلو', 'potato', 'aloo'],
    'Tomato': ['ٹماٹر', 'tomato', 'tamatar'],
    'Chilli': ['مرچ', 'chilli', 'chili', 'mirch'],
    'Onion': ['پیاز', 'onion', 'piaz', 'pyaz'],
    'Gram': ['چنا', 'چنے', 'gram', 'chickpea', 'chana'],
    'Mustard': ['سرسوں', 'کینولا', 'mustard', 'canola', 'sarson'],
  };

  /// Whole-token match (a token may extend the word: 'پانیوں', 'irrigation');
  /// phrases with spaces match as a phrase. Plain substrings would find
  /// 'آلو' (potato) inside 'ڈالوں'.
  static bool _has(String text, List<String> words) {
    final tokens = text.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
    final padded = ' ${tokens.join(' ')} ';
    return words.any((raw) {
      final w = normalizeVoiceText(raw).trim();
      if (w.isEmpty) return false;
      return w.contains(' ') ? padded.contains(' $w ') : tokens.any((t) => t.startsWith(w));
    });
  }

  static String? topicOf(String q) {
    final t = normalizeVoiceText(q);
    for (final e in _topics.entries) {
      if (_has(t, e.value)) return e.key;
    }
    return null;
  }

  static String? cropIn(String q) {
    final t = normalizeVoiceText(q);
    for (final e in _cropWords.entries) {
      if (_has(t, e.value)) return e.key;
    }
    return null;
  }

  static String _cropName(String c) {
    final t = tr('v:$c');
    return t.startsWith('v:') ? c : t;
  }

  static String _when(Object? inDays) {
    final n = inDays is num ? inDays.toInt() : null;
    if (n == null) return '';
    if (n == 0) return tr('m3_today');
    if (n == 1) return tr('m3_tomorrow');
    return n > 0 ? tr('m3_in_days', {'n': '$n'}) : tr('m3_days_ago', {'n': '${-n}'});
  }

  static ChatMessage _msg(
    String text, {
    String? title,
    List<String> points = const [],
    List<DostAction> actions = const [],
    String? focusCropId,
    bool fallback = false,
  }) => ChatMessage(
    id: newUuid(),
    fromUser: false,
    text: text,
    fallback: fallback,
    title: title,
    keyPoints: points,
    actions: actions,
    source: AnswerSource.offline,
    at: DateTime.now(),
    focusCropId: focusCropId,
  );

  /// Every active crop, step by step: late and due steps first (with
  /// their dates), then what comes next and each crop's stage tip.
  static (List<String>, List<String>) _todayLines(List<Map<String, dynamic>> crops) {
    final urgent = <String>[], later = <String>[];
    for (final c in crops) {
      final name = _cropName('${c['crop']}');
      final steps = [
        if (c['next_irrigation'] is Map) c['next_irrigation'] as Map,
        for (final t in (c['fertiliser_due'] as List? ?? const []))
          if (t is Map) t,
      ];
      for (final t in steps) {
        final n = t['in_days'] is num ? (t['in_days'] as num).toInt() : 0;
        final args = {'crop': name, 'step': '${t['name']}', 'date': '${t['due_date']}', 'n': '${-n}'};
        switch (t['state']) {
          case 'overdue':
            urgent.add(tr('dost_off_today_line_late', args));
          case 'due' when n < 0:
            urgent.add(tr('dost_off_today_line_late', args));
          case 'due':
            urgent.add(tr('dost_off_today_line_due', args));
          case 'postponed':
            urgent.add(tr('dost_off_today_line_hold', args));
          case 'upcoming':
            later.add(tr('dost_off_today_line_due', args));
        }
      }
      if (c['harvest_due_now'] == true && c['harvest_window'] != null) {
        urgent.add(tr('dost_off_today_line_harvest', {'crop': name, 'window': '${c['harvest_window']}'}));
      }
      if (c['stage'] != null && c['stage_tip'] != null) {
        later.add(tr('dost_off_today_line_stage', {'crop': name, 'stage': '${c['stage']}', 'tip': '${c['stage_tip']}'}));
      }
    }
    return (urgent, later);
  }

  /// Pure function of the question and the context packet (unit tested).
  static ChatMessage answer(String q, Map<String, dynamic> ctx, String lang, {String? focusCropId}) {
    final topic = topicOf(q);
    final asked = cropIn(q);
    final crops = [
      for (final c in (ctx['crops'] as List? ?? const []))
        if (c is Map) Map<String, dynamic>.from(c),
    ];
    Map<String, dynamic>? focus = ctx['focus_crop'] is Map ? Map<String, dynamic>.from(ctx['focus_crop'] as Map) : null;
    // "my cotton": the question names another crop than the focused one, so
    // answer from that crop's own dashboard (every active crop is in `crops`).
    final briefOfAsked = asked == null ? null : crops.where((c) => c['crop'] == asked).firstOrNull;
    if (asked != null) {
      if (focus?['crop'] != asked) focus = briefOfAsked;
    } else {
      focus ??= crops.length == 1 ? crops.first : null;
    }
    final cropName = _cropName((focus?['crop'] ?? briefOfAsked?['crop'] ?? asked ?? '') as String);
    final id = (focus?['crop_id'] ?? briefOfAsked?['crop_id']) as String?;
    final dash = id == null
        ? null
        : DostAction(DostActionType.openCropDashboard, cropId: id, crop: focus?['crop'] as String?);

    switch (topic) {
      case 'irrigation' when focus != null && focus['next_irrigation'] is Map:
        final n = focus['next_irrigation'] as Map;
        final state = n['state'];
        final extra = state == 'postponed'
            ? tr('dost_off_irr_hold')
            : (state == 'overdue' ? tr('dost_off_irr_late') : '');
        return _msg(
          '${tr('dost_off_irr', {'crop': cropName, 'name': '${n['name']}', 'date': '${n['due_date']}', 'when': _when(n['in_days'])})} $extra'
              .trim(),
          actions: [?dash],
          focusCropId: id,
        );
      case 'fertilizer' when focus != null && (focus['fertiliser_due'] as List? ?? const []).isNotEmpty:
        final due = [
          for (final t in focus['fertiliser_due'] as List)
            if (t is Map) t,
        ];
        return _msg(
          tr('dost_off_fert', {'crop': cropName}),
          points: [for (final t in due) '${t['name']} (${t['due_date']}): ${t['detail'] ?? ''}'.trim()],
          actions: [?dash],
          focusCropId: id,
        );
      case 'stage' when focus != null && focus['stage'] != null:
        return _msg(
          tr('dost_off_stage', {
            'crop': cropName,
            'stage': '${focus['stage']}',
            'n': '${focus['days_since_sowing'] ?? ''}',
          }),
          points: [
            if (focus['stage_tip'] != null) '${focus['stage_tip']}',
            if (focus['next_stage'] != null) tr('dost_off_next_stage', {'stage': '${focus['next_stage']}'}),
          ],
          actions: [?dash],
          focusCropId: id,
        );
      case 'harvest' when focus != null && focus['harvest_window'] != null:
        final harvestNote = focus['harvest_overdue'] == true
            ? tr('dost_off_harvest_overdue')
            : (focus['harvest_due_now'] == true ? tr('dost_off_harvest_now') : '');
        return _msg(
          '${tr('dost_off_harvest', {'crop': cropName, 'window': '${focus['harvest_window']}'})} $harvestNote'.trim(),
          actions: [?dash],
          focusCropId: id,
        );
      case 'disease' when focus != null && (focus['watch_for_now'] as List? ?? const []).isNotEmpty:
        return _msg(
          tr('dost_off_watch', {'crop': cropName, 'list': (focus['watch_for_now'] as List).join('، ')}),
          actions: [
            DostAction(DostActionType.openDiseaseScan, crop: focus['crop'] as String?),
            ?dash,
          ],
          focusCropId: id,
        );
      case 'weather':
        final w = ctx['weather'];
        if (w is Map && w['available'] != false) {
          final alerts = [for (final a in (w['alerts'] as List? ?? const [])) '$a'];
          final days = [
            for (final d in (w['days'] as List? ?? const []))
              if (d is Map) d,
          ];
          return _msg(
            alerts.isEmpty ? tr('dost_off_wx_calm') : tr('dost_off_wx_alerts'),
            points: [
              ...alerts,
              for (final d in days)
                tr('dost_off_wx_day', {
                  'date': '${d['date']}',
                  'max': '${d['t_max'] ?? '–'}',
                  'min': '${d['t_min'] ?? '–'}',
                  'mm': '${d['rain_mm'] ?? 0}',
                }),
            ],
            actions: [const DostAction(DostActionType.openCropHub)],
          );
        }
      case 'price':
        final rates = [
          for (final r in (ctx['mandi_rates_pkr_per_maund'] as List? ?? const []))
            if (r is Map) r,
        ];
        final mine = asked == null
            ? rates
            : rates.where((r) => '${r['crop']}'.toLowerCase() == asked.toLowerCase()).toList();
        if (mine.isNotEmpty) {
          return _msg(
            tr('dost_off_rates'),
            points: [
              for (final r in mine.take(4))
                tr('dost_off_rate', {
                  'crop': _cropName('${r['crop']}'),
                  'avg': '${r['avg']}',
                  'min': '${r['min']}',
                  'max': '${r['max']}',
                }),
            ],
            actions: [DostAction(DostActionType.openMarketRates, crop: asked)],
          );
        }
      case 'deal':
        final deals = [
          for (final d in (ctx['my_deals'] as List? ?? const []))
            if (d is Map) d,
        ];
        if (deals.isNotEmpty) {
          final d = deals.first;
          return _msg(
            tr('dost_off_deal', {
              'n': '${deals.length}',
              'qty': '${d['quantity_maund']}',
              'price': '${d['agreed_price_pkr_per_maund']}',
              'status': tr('dost_deal_${d['status']}').startsWith('dost_deal_')
                  ? '${d['status']}'
                  : tr('dost_deal_${d['status']}'),
            }),
            actions: [const DostAction(DostActionType.openOrders)],
          );
        }
      case 'sowing':
        return _msg(tr('dost_off_sowing'), actions: [DostAction(DostActionType.openPlantingAdvisor, crop: asked)]);
      case 'today' when crops.isNotEmpty:
        final mine = asked == null ? crops : crops.where((c) => c['crop'] == asked).toList();
        final (urgent, later) = _todayLines(mine.isEmpty ? crops : mine);
        return _msg(
          urgent.isEmpty ? tr('dost_off_today_none') : tr('dost_off_today'),
          points: [...urgent, ...later].take(8).toList(),
          actions: const [DostAction(DostActionType.openCropHub)],
        );
    }

    // Schedule questions need a crop on record: offer to add one.
    final needsCrop = crops.isEmpty && const {'irrigation', 'fertilizer', 'stage', 'harvest', 'today'}.contains(topic);
    final addCrop = needsCrop ? DostAction(DostActionType.addCrop, crop: asked) : null;
    final faq = matchFaq(q);
    if (faq != null) {
      return _msg(
        lang == 'ur' ? faq.answerUr : faq.answerEn,
        title: lang == 'ur' ? faq.questionUr : faq.questionEn,
        actions: [?addCrop],
      );
    }
    if (topic == 'disease') {
      return _msg(tr('dost_off_disease'), actions: [DostAction(DostActionType.openDiseaseScan, crop: asked)]);
    }
    if (addCrop != null) return _msg(tr('dost_off_add_crop'), actions: [addCrop]);
    return _msg(
      tr('dost_off_unknown'),
      actions: const [DostAction(DostActionType.openCommonQuestions), DostAction(DostActionType.openSupport)],
      fallback: true,
    );
  }
}

/// Server first; on a network error, a 5xx or no server at all, one retry
/// after 3 s (SDS Table 2.x "LLM Inference Triggered"), then the phone's
/// offline answer, marked as such.
class RobustDost implements DostService {
  final DostService? remote;
  final DostService offline;
  final Duration retryAfter;
  const RobustDost({this.remote, this.offline = const OfflineDost(), this.retryAfter = const Duration(seconds: 3)});

  static bool _retryable(Object e) =>
      e is SocketException ||
      e is http.ClientException ||
      e is HttpException ||
      (e is ApiException && e.statusCode >= 500);

  @override
  Future<ChatMessage> ask(DostRequest req) async {
    final r = remote;
    if (r != null) {
      for (var attempt = 0; attempt < 2; attempt++) {
        try {
          return await r.ask(req);
        } catch (e) {
          if (attempt == 0 && _retryable(e)) {
            await Future<void>.delayed(retryAfter);
            continue;
          }
          break;
        }
      }
    }
    return offline.ask(req);
  }
}

String? _env(String key) {
  if (!dotenv.isInitialized) return null;
  final v = dotenv.env[key]?.trim();
  return v == null || v.isEmpty ? null : v.replaceAll(RegExp(r'/+$'), '');
}

/// ZARAI_BRAIN_URL set: talk to zarai_brain directly. Else API_BASE_URL set:
/// the backend proxy. Neither (tests, no .env): offline answers only.
final dostServiceProvider = Provider<DostService>((_) {
  final brain = _env('ZARAI_BRAIN_URL');
  if (brain != null)
    return RobustDost(
      remote: HttpDostService(brainUrl: brain, brainKey: _env('ZARAI_BRAIN_KEY')),
    );
  if (_env('API_BASE_URL') != null) return RobustDost(remote: HttpDostService());
  return const RobustDost();
});
