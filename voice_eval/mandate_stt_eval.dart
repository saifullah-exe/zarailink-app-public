// How well spoken mandates survive STT: parse the transcript and the reference
// text of every mandate row and compare the extracted fields.
//   dart run voice_eval/mandate_stt_eval.dart voice_eval/results/hyp_small.csv
import 'intent_eval.dart' show rows;
import '../lib/core/voice/mandate_parser.dart';

Map<String, Object?> fields(MandateDraft d) => {
      'reserve': d.reservationPrice, 'preferred': d.preferredPrice, 'counter': d.counterPrice,
      'qtyKg': d.quantityKg, 'minOrderKg': d.minOrderKg, 'days': d.deadlineDays,
      'score': d.minBuyerScore, 'crop': d.crop,
    };

void main(List<String> args) {
  final ref = {for (final r in rows('voice_eval/commands.csv')) r['id']!: r};
  var rowsOk = 0, rowsN = 0, fieldsOk = 0, fieldsN = 0;
  for (final r in rows(args[0])) {
    final id = r['file']!.split('_').first;
    if (ref[id]?['category'] != 'mandate') continue;
    final want = fields(parseMandate(ref[id]!['text']!));
    final got = fields(parseMandate(r['hyp'] ?? ''));
    final expected = want.entries.where((e) => e.value != null).toList();
    if (expected.isEmpty) continue; // accept / reject rows carry no values
    final wrong = expected.where((e) => got[e.key] != e.value).toList();
    rowsN++;
    fieldsN += expected.length;
    fieldsOk += expected.length - wrong.length;
    if (wrong.isEmpty) {
      rowsOk++;
    } else {
      print('MISS ${r['file']}  want ${Map.fromEntries(wrong)}  got '
          '${{for (final e in wrong) e.key: got[e.key]}}  | ${r['hyp']}');
    }
  }
  print('mandate rows fully correct: $rowsOk/$rowsN = ${(100 * rowsOk / rowsN).toStringAsFixed(1)}%');
  print('mandate fields correct:     $fieldsOk/$fieldsN = ${(100 * fieldsOk / fieldsN).toStringAsFixed(1)}%');
}
