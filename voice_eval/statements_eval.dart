// Checks voice_eval/test_statements.csv against the app's own understanding code.
//   dart run voice_eval/statements_eval.dart             -> the written text (rules only)
//   dart run voice_eval/statements_eval.dart hyp.csv     -> transcripts of recordings
//                                                           (file,hyp; files named {id}_{speaker}_{condition}.wav)
//   add --statements voice_eval/prompts_pa.csv to check another file in the same format
// Each row's `expect` lists key=value pairs separated by ';':
//   command / faq rows: action=<screen|faq|none>, crop=<crop>, faq=<faq id>
//   listing rows:       qtyKg, reserve, preferred, counter, unit, days, minOrderKg, score, crop
//   offer rows:         reply=<accept|reject|none>
import 'intent_eval.dart' show rows;
import 'statements_check.dart';

void main(List<String> arguments) {
  final args = [...arguments];
  final at = args.indexOf('--statements');
  final file = at >= 0 ? args[at + 1] : 'voice_eval/test_statements.csv';
  if (at >= 0) args.removeRange(at, at + 2);
  final statements = {for (final r in rows(file)) if (r['feature'] != 'free') r['id']!: r}; // free speech: nothing to check
  // (statement id, condition, text to understand)
  final inputs = args.isEmpty
      ? [for (final r in statements.values) (r['id']!, 'written', r['text']!)]
      : [
          for (final r in rows(args[0]))
            (r['file']!.split('_').first, r['file']!.split('.').first.split('_').skip(2).join('_'),
                r['hyp'] ?? ''),
        ];
  final score = <String, List<int>>{}; // group -> [correct, total]
  void count(String group, bool ok) {
    final s = score.putIfAbsent(group, () => [0, 0]);
    s[1]++;
    if (ok) s[0]++;
  }

  for (final (id, cond, text) in inputs) {
    final st = statements[id];
    if (st == null) continue;
    final wrong = mismatches(st['feature']!, st['expect']!, text);
    final ok = wrong.isEmpty;
    for (final g in ['ALL', st['feature']!, st['lang']!, if (cond != 'written') 'cond:$cond']) {
      count(g, ok);
    }
    if (!ok) print('MISS $id ($cond) want ${st['expect']}  got $wrong  | $text');
  }
  for (final e in score.entries) {
    final s = e.value;
    print('${e.key.padRight(12)} ${s[0]}/${s[1]} = ${(100 * s[0] / s[1]).toStringAsFixed(1)}%');
  }
}
