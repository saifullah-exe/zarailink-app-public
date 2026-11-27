// The app's voice understanding, compiled to JavaScript for the Voice Lab page:
//   dart compile js -O2 -o voice_server/lab/understand.js voice_eval/lab/lab_main.dart
// Exposes window.zlUnderstand(text) -> JSON with everything the app would do, and
// window.zlCheck(feature, expect, text) -> JSON of mismatches against a test statement.
import 'dart:convert';
import 'dart:js_interop';

import '../../lib/core/voice/intent_router.dart';
import '../../lib/core/voice/mandate_parser.dart';
import '../../lib/features/home/voice_understanding.dart';
import '../statements_check.dart';

@JS('zlUnderstand')
external set _zlUnderstand(JSFunction f);

@JS('zlCheck')
external set _zlCheck(JSFunction f);

String _num(double? v) => v == null ? '' : (v == v.roundToDouble() ? '${v.toInt()}' : '$v');

String understandAll(String text) {
  final c = understandCommand(text, allowed: farmerIntents); // the farmer mic
  final d = parseMandate(text);
  return jsonEncode({
    'normalized': normalizeVoiceText(text),
    'command': {
      'action': c.action,
      'exact': c.exact,
      'rateCrop': c.rateCrop,
      'faq': c.faq == null
          ? null
          : {'id': c.faq!.id, 'question': c.faq!.questionUr, 'answer': c.faq!.answerUr},
    },
    'listing': {
      'crop': d.crop,
      'quantityMaund': d.quantityKg == null ? '' : _num(d.quantityKg! / 40),
      'reservationPrice': _num(d.reservationPrice),
      'preferredPrice': _num(d.preferredPrice),
      'counterPrice': _num(d.counterPrice),
      'priceUnit': d.priceUnit,
      'deadlineDays': d.deadlineDays,
      'minOrderMaund': d.minOrderKg == null ? '' : _num(d.minOrderKg! / 40),
      'minBuyerScore': _num(d.minBuyerScore),
      'readBack': mandateSummaryUrdu(d),
    },
    'offerReply': offerReply(text)?.name,
  });
}

void main() {
  _zlUnderstand = ((JSString t) => understandAll(t.toDart).toJS).toJS;
  // zlCheck(feature, expect, text) -> JSON {"key": got, ...}; {} means the app got it right
  _zlCheck = ((JSString feature, JSString expect, JSString text) =>
      jsonEncode(mismatches(feature.toDart, expect.toDart, text.toDart)).toJS).toJS;
}
