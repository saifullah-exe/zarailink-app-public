// Shared by statements_eval.dart, test/statements_test.dart and the Voice Lab
// (compiled to JavaScript): what the app does with a sentence, and whether that
// matches a test statement's `expect` column. No dart:io here.
import '../lib/core/voice/intent_router.dart';
import '../lib/core/voice/mandate_parser.dart';
import '../lib/features/home/voice_understanding.dart';

String _num(double? v) => v == null ? '' : (v == v.roundToDouble() ? '${v.toInt()}' : '$v');

/// What the app does with [text] for this kind of statement, as key -> value.
///   command / faq: action=<screen|faq|none>, crop=<crop whose rate is spoken>, faq=<faq id>
///   listing:       qtyKg, reserve, preferred, counter, unit, days, minOrderKg, score, crop
///   offer:         reply=<accept|reject|none>
Map<String, String> actual(String feature, String text) {
  switch (feature) {
    case 'listing':
      final d = parseMandate(text);
      return {
        'qtyKg': _num(d.quantityKg), 'reserve': _num(d.reservationPrice),
        'preferred': _num(d.preferredPrice), 'counter': _num(d.counterPrice),
        'unit': d.priceUnit ?? '', 'days': d.deadlineDays?.toString() ?? '',
        'minOrderKg': _num(d.minOrderKg), 'score': _num(d.minBuyerScore), 'crop': d.crop ?? '',
      };
    case 'offer':
      return {'reply': offerReply(text)?.name ?? 'none'};
    default: // command, faq: what the farmer's main mic does (same screen mask as the app)
      final c = understandCommand(text, allowed: farmerIntents);
      return {'action': c.action, 'crop': c.rateCrop ?? '', 'faq': c.faq?.id ?? ''};
  }
}

/// "action=insights;crop=wheat" -> {action: insights, crop: wheat}
Map<String, String> parseExpect(String spec) => {
      for (final part in spec.split(';').where((p) => p.contains('=')))
        part.split('=').first.trim(): part.split('=').skip(1).join('=').trim(),
    };

/// Keys whose value differs from the expectation (empty = correct), with what the app produced.
Map<String, String?> mismatches(String feature, String expect, String text) {
  final got = actual(feature, text);
  return {
    for (final e in parseExpect(expect).entries)
      if (got[e.key] != e.value) e.key: got[e.key],
  };
}
